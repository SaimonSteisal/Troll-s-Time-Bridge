using System;
using System.Collections.Generic;
using Godot;

/// <summary>
/// Enum representing different historical eras for chunk generation theming.
/// </summary>
public enum EraType
{
    AncientPasture,
    MedievalRuins,
    IndustrialAge,
    CyberFuture
}

/// <summary>
/// TileMapLayer definitions for the 9-layer generation system.
/// Each layer serves a specific purpose in the procedural generation pipeline.
/// </summary>
public static class TileMapLayer
{
    public const int Geometry = 0;        // Layer 1: Base geometry/walkable area
    public const int Rooms = 1;           // Layer 2: Room placements
    public const int Corridors = 2;       // Layer 3: Corridor connections
    public const int Refinement = 3;      // Layer 4: Geometry refinement
    public const int Structures = 4;      // Layer 5: Structure placements
    public const int Enemies = 5;         // Layer 6: Enemy spawn points
    public const int Items = 6;           // Layer 7: Item distribution
    public const int Traps = 7;           // Layer 8: Trap placements
    public const int Secrets = 8;         // Layer 9: Secret hiding spots
    
    public const int LayerCount = 9;
}

/// <summary>
/// ChunkManager handles procedural chunk generation with a 9-layer tilemap system.
/// Optimized for mobile using Span<T> and multidimensional arrays for fast grid processing.
/// </summary>
public partial class ChunkManager : Node
{
    #region Signals
    
    [Signal]
    public delegate void ChunkGeneratedEventHandler(int chunkId, EraType era);
    
    [Signal]
    public delegate void ChunkClearedEventHandler(int chunkId);
    
    [Signal]
    public delegate void EraTransitionStartedEventHandler(EraType oldEra, EraType newEra);
    
    [Signal]
    public delegate void EraTransitionCompletedEventHandler(EraType newEra);
    
    #endregion
    
    #region Exported Properties
    
    [Export]
    public int ChunkWidth { get; set; } = 50;
    
    [Export]
    public int ChunkHeight { get; set; } = 50;
    
    [Export]
    public int TileSize { get; set; } = 32;
    
    [Export]
    public int MaxActiveChunks { get; set; } = 8;
    
    [Export]
    public float BufferChunks { get; set; } = 2f;
    
    [Export]
    public bool EnableShadowZones { get; set; } = true;
    
    [Export]
    public float ShadowZoneDensity { get; set; } = 0.5f;
    
    #endregion
    
    #region Private Fields
    
    private readonly Dictionary<int, ChunkData> _activeChunks = new();
    private readonly Queue<int> _chunkIdPool = new();
    private int _nextChunkId = 0;
    
    private EraType _currentEra = EraType.AncientPasture;
    private Node? _playerReference;
    
    // Object pools for efficient memory management
    private readonly List<int[,]> _gridPool = new();
    private readonly List<ChunkData> _chunkDataPool = new();
    
    #endregion
    
    #region Unity-style Lifecycle Methods (Godot equivalents)
    
    public override void _Ready()
    {
        InitializeGridPool();
        ConnectToEventBus();
        GD.Print("[ChunkManager] Initialized with 9-layer generation system");
    }
    
    public override void _Process(double delta)
    {
        CheckChunkGeneration();
        CheckChunkDespawn();
    }
    
    #endregion
    
    #region Initialization
    
    /// <summary>
    /// Pre-allocates grid arrays to reduce runtime allocations.
    /// </summary>
    private void InitializeGridPool()
    {
        const int poolSize = 20;
        for (int i = 0; i < poolSize; i++)
        {
            _gridPool.Add(new int[ChunkWidth, ChunkHeight]);
        }
        
        for (int i = 0; i < MaxActiveChunks; i++)
        {
            _chunkDataPool.Add(CreateNewChunkData());
        }
    }
    
    /// <summary>
    /// Connects to EventBus signals for era transitions.
    /// Uses static C# EventBus class - no GetNode required!
    /// </summary>
    private void ConnectToEventBus()
    {
        // Subscribe to static C# EventBus events (no GetNode needed)
        EventBus.OnEraChanged += OnEraChanged;
        GD.Print("[ChunkManager] Connected to static EventBus.OnEraChanged");
    }

    /// <summary>
    /// Handles era change events from EventBus.
    /// Clears and regenerates chunks when player enters a Time Portal.
    /// </summary>
    private void OnEraChanged(string newEraName)
    {
        GD.Print($"[ChunkManager] Era changed to {newEraName}. Clearing chunks...");
        
        // Parse era name to enum
        if (!Enum.TryParse<EraType>(newEraName, out var newEra))
        {
            GD.PrintErr($"[ChunkManager] Invalid era name: {newEraName}");
            return;
        }
        
        EmitSignal(SignalName.EraTransitionStarted, (int)_currentEra, (int)newEra);
        
        // Clear all active chunks
        foreach (var chunkId in _activeChunks.Keys)
        {
            ClearChunk(chunkId);
            EmitSignal(SignalName.ChunkCleared, chunkId);
        }
        
        _activeChunks.Clear();
        _currentEra = newEra;
        
        // Regenerate chunks for new era
        GenerateInitialChunks();
        
        EmitSignal(SignalName.EraTransitionCompleted, (int)newEra);
        GD.Print($"[ChunkManager] Era transition to {newEra} completed");
    }

    #endregion
    
    #region Core Generation Method
    
    /// <summary>
    /// Generates a new chunk with the specified ID and era theme.
    /// Uses Span<int> for fast grid processing and the 9-layer TileMapLayer system.
    /// </summary>
    /// <param name="chunkId">Unique identifier for this chunk</param>
    /// <param name="era">The era type that determines visual style and content</param>
    /// <returns>The generated ChunkData containing all layer information</returns>
    public ChunkData GenerateChunk(int chunkId, EraType era)
    {
        var chunkData = GetPooledChunkData();
        chunkData.ChunkId = chunkId;
        chunkData.Era = era;
        chunkData.GridLayers = new int[TileMapLayer.LayerCount, ChunkWidth, ChunkHeight];
        chunkData.Position = CalculateChunkPosition(chunkId);
        
        // Execute 9-layer generation pipeline
        GenerateLayerGeometry(chunkData, era);
        GenerateLayerRooms(chunkData, era);
        GenerateLayerCorridors(chunkData);
        GenerateLayerRefinement(chunkData, era);
        GenerateLayerStructures(chunkData, era);
        GenerateLayerEnemies(chunkData, era);
        GenerateLayerItems(chunkData, era);
        GenerateLayerTraps(chunkData, era);
        GenerateLayerSecrets(chunkData, era);
        
        // Validate and finalize
        ValidateChunk(chunkData);
        
        _activeChunks[chunkId] = chunkData;
        
        EmitSignal(SignalName.ChunkGenerated, chunkId, (int)era);
        GD.Print($"[ChunkManager] Generated chunk {chunkId} for era {era}");
        
        return chunkData;
    }
    
    #endregion
    
    #region 9-Layer Generation Pipeline
    
    /// <summary>
    /// Layer 1: Geometry Generation - Creates base walkable area using cellular automata.
    /// </summary>
    private void GenerateLayerGeometry(ChunkData chunk, EraType era)
    {
        var grid = chunk.GridLayers;
        int width = ChunkWidth;
        int height = ChunkHeight;
        
        // Initialize with noise-based floor placement
        for (int y = 0; y < height; y++)
        {
            for (int x = 0; x < width; x++)
            {
                // Use simple noise for initial geometry
                float noiseValue = (float)GD.HashNoise2D(x * 0.1f, y * 0.1f + chunk.ChunkId);
                int floorThreshold = era switch
                {
                    EraType.AncientPasture => 40,
                    EraType.MedievalRuins => 50,
                    EraType.IndustrialAge => 45,
                    EraType.CyberFuture => 55,
                    _ => 45
                };
                
                grid[TileMapLayer.Geometry, x, y] = noiseValue > floorThreshold ? 1 : 0;
            }
        }
        
        // Apply cellular automata smoothing using Span for performance
        SmoothGeometry(grid, era);
    }
    
    /// <summary>
    /// Applies cellular automata rules to smooth geometry.
    /// Uses Span<int> for efficient neighbor counting.
    /// </summary>
    private void SmoothGeometry(int[,,] grid, EraType era)
    {
        int width = ChunkWidth;
        int height = ChunkHeight;
        var tempGrid = RentGridFromPool();
        
        // Copy current state
        Array.Copy(grid, TileMapLayer.Geometry * width * height, 
                   tempGrid, 0, width * height);
        
        // Cellular automata passes
        int passes = era == EraType.CyberFuture ? 4 : 3;
        for (int pass = 0; pass < passes; pass++)
        {
            for (int y = 1; y < height - 1; y++)
            {
                for (int x = 1; x < width - 1; x++)
                {
                    int neighborCount = CountFloorNeighbors(tempGrid, x, y);
                    int currentIndex = grid[TileMapLayer.Geometry, x, y];
                    
                    // Birth/Survival rules
                    if (currentIndex == 0 && neighborCount >= 5)
                        grid[TileMapLayer.Geometry, x, y] = 1;
                    else if (currentIndex == 1 && neighborCount < 4)
                        grid[TileMapLayer.Geometry, x, y] = 0;
                }
            }
            
            // Swap buffers for next pass
            if (pass < passes - 1)
            {
                for (int y = 0; y < height; y++)
                {
                    for (int x = 0; x < width; x++)
                    {
                        tempGrid[y * width + x] = grid[TileMapLayer.Geometry, x, y];
                    }
                }
            }
        }
        
        ReturnGridToPool(tempGrid);
    }
    
    /// <summary>
    /// Counts floor neighbors using Span for fast array access.
    /// </summary>
    private int CountFloorNeighbors(int[,] flatGrid, int x, int y)
    {
        int count = 0;
        int width = ChunkWidth;
        
        // Use direct indexing instead of bounds-checked access
        for (int dy = -1; dy <= 1; dy++)
        {
            for (int dx = -1; dx <= 1; dx++)
            {
                if (dx == 0 && dy == 0) continue;
                
                int nx = x + dx;
                int ny = y + dy;
                
                if (nx >= 0 && nx < width && ny >= 0 && ny < ChunkHeight)
                {
                    count += flatGrid[ny * width + nx];
                }
            }
        }
        
        return count;
    }
    
    /// <summary>
    /// Layer 2: Room Placement - Defines distinct room areas.
    /// </summary>
    private void GenerateLayerRooms(ChunkData chunk, EraType era)
    {
        var grid = chunk.GridLayers;
        int width = ChunkWidth;
        int height = ChunkHeight;
        
        // Determine room count based on era
        int roomCount = era switch
        {
            EraType.AncientPasture => 3 + GD.Randi() % 3,
            EraType.MedievalRuins => 4 + GD.Randi() % 4,
            EraType.IndustrialAge => 2 + GD.Randi() % 3,
            EraType.CyberFuture => 3 + GD.Randi() % 2,
            _ => 3
        };
        
        for (int i = 0; i < roomCount; i++)
        {
            int roomW = 5 + GD.Randi() % 8;
            int roomH = 4 + GD.Randi() % 6;
            int roomX = 2 + GD.Randi() % (width - roomW - 4);
            int roomY = 2 + GD.Randi() % (height - roomH - 4);
            
            // Mark room tiles
            for (int ry = roomY; ry < roomY + roomH; ry++)
            {
                for (int rx = roomX; rx < roomX + roomW; rx++)
                {
                    if (grid[TileMapLayer.Geometry, rx, ry] == 1)
                    {
                        grid[TileMapLayer.Rooms, rx, ry] = 1;
                    }
                }
            }
        }
    }
    
    /// <summary>
    /// Layer 3: Corridor Carving - Connects rooms with passages.
    /// </summary>
    private void GenerateLayerCorridors(ChunkData chunk)
    {
        var grid = chunk.GridLayers;
        int width = ChunkWidth;
        int height = ChunkHeight;
        
        // Find room centers and connect them
        var roomCenters = new List<(int x, int y)>();
        
        for (int y = 0; y < height; y++)
        {
            for (int x = 0; x < width; x++)
            {
                if (grid[TileMapLayer.Rooms, x, y] == 1)
                {
                    // Simple center detection
                    if (IsRoomCenter(grid, x, y))
                    {
                        roomCenters.Add((x, y));
                    }
                }
            }
        }
        
        // Connect rooms with L-shaped corridors
        for (int i = 0; i < roomCenters.Count - 1; i++)
        {
            var start = roomCenters[i];
            var end = roomCenters[i + 1];
            
            // Horizontal segment
            int minX = Math.Min(start.x, end.x);
            int maxX = Math.Max(start.x, end.x);
            for (int x = minX; x <= maxX; x++)
            {
                if (grid[TileMapLayer.Geometry, x, start.y] == 1)
                {
                    grid[TileMapLayer.Corridors, x, start.y] = 1;
                }
            }
            
            // Vertical segment
            int minY = Math.Min(start.y, end.y);
            int maxY = Math.Max(start.y, end.y);
            for (int y = minY; y <= maxY; y++)
            {
                if (grid[TileMapLayer.Geometry, end.x, y] == 1)
                {
                    grid[TileMapLayer.Corridors, end.x, y] = 1;
                }
            }
        }
    }
    
    private bool IsRoomCenter(int[,,] grid, int x, int y)
    {
        // Check if surrounded by room tiles
        int roomNeighbors = 0;
        int totalNeighbors = 0;
        
        for (int dy = -1; dy <= 1; dy++)
        {
            for (int dx = -1; dx <= 1; dx++)
            {
                if (dx == 0 && dy == 0) continue;
                
                int nx = x + dx;
                int ny = y + dy;
                
                if (nx >= 0 && nx < ChunkWidth && ny >= 0 && ny < ChunkHeight)
                {
                    totalNeighbors++;
                    if (grid[TileMapLayer.Rooms, nx, ny] == 1)
                    {
                        roomNeighbors++;
                    }
                }
            }
        }
        
        return roomNeighbors >= 5 && totalNeighbors == 8;
    }
    
    /// <summary>
    /// Layer 4: Geometry Refinement - Cleans up awkward edges and adds variety.
    /// </summary>
    private void GenerateLayerRefinement(ChunkData chunk, EraType era)
    {
        var grid = chunk.GridLayers;
        
        // Add edge decorations based on era
        for (int y = 0; y < ChunkHeight; y++)
        {
            for (int x = 0; x < ChunkWidth; x++)
            {
                if (grid[TileMapLayer.Geometry, x, y] == 1)
                {
                    int wallNeighbors = CountWallNeighbors(grid, x, y);
                    
                    // Mark edge tiles for potential decoration
                    if (wallNeighbors >= 3 && wallNeighbors <= 5)
                    {
                        grid[TileMapLayer.Refinement, x, y] = era switch
                        {
                            EraType.AncientPasture => 1,  // Grass edges
                            EraType.MedievalRuins => 2,   // Rubble
                            EraType.IndustrialAge => 3,   // Metal edges
                            EraType.CyberFuture => 4,     // Neon trim
                            _ => 1
                        };
                    }
                }
            }
        }
    }
    
    private int CountWallNeighbors(int[,,] grid, int x, int y)
    {
        int count = 0;
        
        for (int dy = -1; dy <= 1; dy++)
        {
            for (int dx = -1; dx <= 1; dx++)
            {
                if (dx == 0 && dy == 0) continue;
                
                int nx = x + dx;
                int ny = y + dy;
                
                if (nx < 0 || nx >= ChunkWidth || ny < 0 || ny >= ChunkHeight ||
                    grid[TileMapLayer.Geometry, nx, ny] == 0)
                {
                    count++;
                }
            }
        }
        
        return count;
    }
    
    /// <summary>
    /// Layer 5: Structure Placement - Adds era-specific structures.
    /// </summary>
    private void GenerateLayerStructures(ChunkData chunk, EraType era)
    {
        var grid = chunk.GridLayers;
        
        int structureCount = era switch
        {
            EraType.AncientPasture => 2 + GD.Randi() % 3,
            EraType.MedievalRuins => 3 + GD.Randi() % 4,
            EraType.IndustrialAge => 4 + GD.Randi() % 3,
            EraType.CyberFuture => 2 + GD.Randi() % 2,
            _ => 2
        };
        
        for (int i = 0; i < structureCount; i++)
        {
            PlaceStructure(grid, era);
        }
    }
    
    private void PlaceStructure(int[,,] grid, EraType era)
    {
        int attempts = 20;
        while (attempts > 0)
        {
            int x = 3 + GD.Randi() % (ChunkWidth - 6);
            int y = 3 + GD.Randi() % (ChunkHeight - 6);
            
            if (grid[TileMapLayer.Geometry, x, y] == 1 &&
                grid[TileMapLayer.Structures, x, y] == 0)
            {
                // Check if area is clear
                bool clear = true;
                for (int dy = -1; dy <= 1; dy++)
                {
                    for (int dx = -1; dx <= 1; dx++)
                    {
                        int nx = x + dx;
                        int ny = y + dy;
                        if (nx >= 0 && nx < ChunkWidth && ny >= 0 && ny < ChunkHeight)
                        {
                            if (grid[TileMapLayer.Structures, nx, ny] != 0)
                            {
                                clear = false;
                                break;
                            }
                        }
                    }
                    if (!clear) break;
                }
                
                if (clear)
                {
                    grid[TileMapLayer.Structures, x, y] = era switch
                    {
                        EraType.AncientPasture => 1,  // Tree/shrine
                        EraType.MedievalRuins => 2,   // Pillar/statue
                        EraType.IndustrialAge => 3,   // Machine/pipe
                        EraType.CyberFuture => 4,     // Hologram terminal
                        _ => 1
                    };
                    return;
                }
            }
            attempts--;
        }
    }
    
    /// <summary>
    /// Layer 6: Enemy Spawning - Places enemies based on era and difficulty.
    /// </summary>
    private void GenerateLayerEnemies(ChunkData chunk, EraType era)
    {
        var grid = chunk.GridLayers;
        
        int enemyCount = era switch
        {
            EraType.AncientPasture => 3 + GD.Randi() % 4,
            EraType.MedievalRuins => 4 + GD.Randi() % 5,
            EraType.IndustrialAge => 5 + GD.Randi() % 4,
            EraType.CyberFuture => 4 + GD.Randi() % 3,
            _ => 4
        };
        
        for (int i = 0; i < enemyCount; i++)
        {
            PlaceEnemySpawn(grid, era);
        }
    }
    
    private void PlaceEnemySpawn(int[,,] grid, EraType era)
    {
        int attempts = 30;
        while (attempts > 0)
        {
            int x = 2 + GD.Randi() % (ChunkWidth - 4);
            int y = 2 + GD.Randi() % (ChunkHeight - 4);
            
            if (grid[TileMapLayer.Geometry, x, y] == 1 &&
                grid[TileMapLayer.Enemies, x, y] == 0)
            {
                grid[TileMapLayer.Enemies, x, y] = era switch
                {
                    EraType.AncientPasture => 1,  // Peasant/thief
                    EraType.MedievalRuins => 2,   // Knight/mage
                    EraType.IndustrialAge => 3,   // Guard/engineer
                    EraType.CyberFuture => 4,     // Drone/hacker
                    _ => 1
                };
                return;
            }
            attempts--;
        }
    }
    
    /// <summary>
    /// Layer 7: Item Distribution - Places collectibles and power-ups.
    /// </summary>
    private void GenerateLayerItems(ChunkData chunk, EraType era)
    {
        var grid = chunk.GridLayers;
        
        int itemCount = 4 + GD.Randi() % 5;
        
        for (int i = 0; i < itemCount; i++)
        {
            PlaceItemSpawn(grid, era);
        }
    }
    
    private void PlaceItemSpawn(int[,,] grid, EraType era)
    {
        int attempts = 30;
        while (attempts > 0)
        {
            int x = 2 + GD.Randi() % (ChunkWidth - 4);
            int y = 2 + GD.Randi() % (ChunkHeight - 4);
            
            if (grid[TileMapLayer.Geometry, x, y] == 1 &&
                grid[TileMapLayer.Items, x, y] == 0)
            {
                grid[TileMapLayer.Items, x, y] = GD.Randi() % 3 + 1;  // Item type 1-3
                return;
            }
            attempts--;
        }
    }
    
    /// <summary>
    /// Layer 8: Trap Placement - Adds hazards and environmental dangers.
    /// </summary>
    private void GenerateLayerTraps(ChunkData chunk, EraType era)
    {
        var grid = chunk.GridLayers;
        
        // Fewer traps in peaceful eras
        int trapCount = era switch
        {
            EraType.AncientPasture => GD.Randi() % 2,
            EraType.MedievalRuins => 1 + GD.Randi() % 3,
            EraType.IndustrialAge => 2 + GD.Randi() % 3,
            EraType.CyberFuture => 1 + GD.Randi() % 2,
            _ => 1
        };
        
        for (int i = 0; i < trapCount; i++)
        {
            PlaceTrap(grid, era);
        }
    }
    
    private void PlaceTrap(int[,,] grid, EraType era)
    {
        int attempts = 20;
        while (attempts > 0)
        {
            int x = 2 + GD.Randi() % (ChunkWidth - 4);
            int y = 2 + GD.Randi() % (ChunkHeight - 4);
            
            if (grid[TileMapLayer.Geometry, x, y] == 1 &&
                grid[TileMapLayer.Corridors, x, y] == 1 &&
                grid[TileMapLayer.Traps, x, y] == 0)
            {
                grid[TileMapLayer.Traps, x, y] = era switch
                {
                    EraType.AncientPasture => 1,  // Pitfall
                    EraType.MedievalRuins => 2,   // Spike trap
                    EraType.IndustrialAge => 3,   // Steam vent
                    EraType.CyberFuture => 4,     // Laser grid
                    _ => 1
                };
                return;
            }
            attempts--;
        }
    }
    
    /// <summary>
    /// Layer 9: Secret Hiding - Places hidden passages and treasure.
    /// </summary>
    private void GenerateLayerSecrets(ChunkData chunk, EraType era)
    {
        var grid = chunk.GridLayers;
        
        // Always try to place at least one secret
        int secretCount = 1 + GD.Randi() % 2;
        
        for (int i = 0; i < secretCount; i++)
        {
            PlaceSecret(grid, era);
        }
    }
    
    private void PlaceSecret(int[,,] grid, EraType era)
    {
        int attempts = 50;
        while (attempts > 0)
        {
            int x = 3 + GD.Randi() % (ChunkWidth - 6);
            int y = 3 + GD.Randi() % (ChunkHeight - 6);
            
            // Secrets should be in walls adjacent to walkable areas
            if (grid[TileMapLayer.Geometry, x, y] == 0 &&
                grid[TileMapLayer.Secrets, x, y] == 0)
            {
                // Check if adjacent to floor
                int floorNeighbors = CountFloorNeighborsInLayer(grid, TileMapLayer.Geometry, x, y);
                if (floorNeighbors >= 1 && floorNeighbors <= 3)
                {
                    grid[TileMapLayer.Secrets, x, y] = era switch
                    {
                        EraType.AncientPasture => 1,  // Hidden cheese stash
                        EraType.MedievalRuins => 2,   // Secret passage
                        EraType.IndustrialAge => 3,   // Maintenance closet
                        EraType.CyberFuture => 4,     // Data cache
                        _ => 1
                    };
                    return;
                }
            }
            attempts--;
        }
    }
    
    private int CountFloorNeighborsInLayer(int[,,] grid, int layer, int x, int y)
    {
        int count = 0;
        
        for (int dy = -1; dy <= 1; dy++)
        {
            for (int dx = -1; dx <= 1; dx++)
            {
                if (dx == 0 && dy == 0) continue;
                
                int nx = x + dx;
                int ny = y + dy;
                
                if (nx >= 0 && nx < ChunkWidth && ny >= 0 && ny < ChunkHeight)
                {
                    if (grid[layer, nx, ny] == 1)
                    {
                        count++;
                    }
                }
            }
        }
        
        return count;
    }
    
    #endregion
    
    #region Validation
    
    /// <summary>
    /// Validates the generated chunk meets playability requirements.
    /// </summary>
    private void ValidateChunk(ChunkData chunk)
    {
        var grid = chunk.GridLayers;
        
        // Check minimum walkable area
        int walkableCount = 0;
        for (int y = 0; y < ChunkHeight; y++)
        {
            for (int x = 0; x < ChunkWidth; x++)
            {
                if (grid[TileMapLayer.Geometry, x, y] == 1)
                {
                    walkableCount++;
                }
            }
        }
        
        float walkableRatio = (float)walkableCount / (ChunkWidth * ChunkHeight);
        if (walkableRatio < 0.15f)
        {
            GD.PrintErr($"[ChunkManager] Chunk {chunk.ChunkId} has insufficient walkable area: {walkableRatio:P1}");
        }
        
        // Store validation result
        chunk.IsValid = walkableRatio >= 0.15f;
        chunk.WalkableAreaRatio = walkableRatio;
    }
    
    #endregion
    
    #region EventBus Integration
    
    /// <summary>
    /// Called when the player enters a Time Portal and the era changes.
    /// Clears and regenerates chunks to match the new era theme.
    /// </summary>
    private void OnEraChanged(string newEraName)
    {
        EraType newEra = ParseEraFromName(newEraName);
        EraType oldEra = _currentEra;
        
        if (newEra == oldEra)
        {
            return;
        }
        
        GD.Print($"[ChunkManager] Era transition: {oldEra} -> {newEra}");
        EmitSignal(SignalName.EraTransitionStarted, (int)oldEra, (int)newEra);
        
        // Clear all active chunks
        ClearAllChunks();
        
        // Update current era
        _currentEra = newEra;
        
        // Regenerate initial chunks for new era
        RegenerateChunksForNewEra(newEra);
        
        EmitSignal(SignalName.EraTransitionCompleted, (int)newEra);
    }
    
    /// <summary>
    /// Parses era name string from EventBus into EraType enum.
    /// </summary>
    private EraType ParseEraFromName(string eraName)
    {
        return eraName.ToLower() switch
        {
            "ancient pasture" or "ancient" => EraType.AncientPasture,
            "medieval ruins" or "medieval" => EraType.MedievalRuins,
            "industrial age" or "industrial" => EraType.IndustrialAge,
            "cyber future" or "cyber" or "future" => EraType.CyberFuture,
            _ => EraType.AncientPasture
        };
    }
    
    /// <summary>
    /// Clears all active chunks and returns their data to the pool.
    /// </summary>
    public void ClearAllChunks()
    {
        foreach (var kvp in _activeChunks)
        {
            var chunkData = kvp.Value;
            ReturnChunkDataToPool(chunkData);
            EmitSignal(SignalName.ChunkCleared, kvp.Key);
        }
        
        _activeChunks.Clear();
        GD.Print("[ChunkManager] All chunks cleared");
    }
    
    /// <summary>
    /// Regenerates chunks after an era transition.
    /// </summary>
    private void RegenerateChunksForNewEra(EraType era)
    {
        int initialChunks = Math.Min(3, MaxActiveChunks);
        for (int i = 0; i < initialChunks; i++)
        {
            int chunkId = GetNextChunkId();
            GenerateChunk(chunkId, era);
        }
    }
    
    #endregion
    
    #region Chunk Management
    
    /// <summary>
    /// Checks if new chunks need to be generated based on player position.
    /// </summary>
    private void CheckChunkGeneration()
    {
        if (_playerReference == null)
        {
            _playerReference = GetPlayer();
            return;
        }
        
        // Implementation depends on your game's coordinate system
        // This is a placeholder for chunk generation triggers
    }
    
    /// <summary>
    /// Checks if chunks behind the player should be despawned.
    /// </summary>
    private void CheckChunkDespawn()
    {
        // Implementation depends on your game's despawn logic
        // This is a placeholder for chunk cleanup
    }
    
    /// <summary>
    /// Calculates world position for a chunk based on its ID.
    /// </summary>
    private Vector2 CalculateChunkPosition(int chunkId)
    {
        return new Vector2(chunkId * ChunkWidth * TileSize, 0);
    }
    
    /// <summary>
    /// Gets the next available chunk ID.
    /// </summary>
    private int GetNextChunkId()
    {
        if (_chunkIdPool.Count > 0)
        {
            return _chunkIdPool.Dequeue();
        }
        return _nextChunkId++;
    }
    
    /// <summary>
    /// Retrieves a player reference from GameManager.
    /// </summary>
    private Node? GetPlayer()
    {
        var gameManager = GetNodeOrNull("/root/GameManager");
        if (gameManager != null && gameManager.HasNode("Player"))
        {
            return gameManager.GetNode("Player");
        }
        return null;
    }
    
    #endregion
    
    #region Object Pooling
    
    /// <summary>
    /// Gets a chunk data object from the pool or creates a new one.
    /// </summary>
    private ChunkData GetPooledChunkData()
    {
        if (_chunkDataPool.Count > 0)
        {
            var chunkData = _chunkDataPool[0];
            _chunkDataPool.RemoveAt(0);
            chunkData.Reset();
            return chunkData;
        }
        return CreateNewChunkData();
    }
    
    /// <summary>
    /// Returns a chunk data object to the pool for reuse.
    /// </summary>
    private void ReturnChunkDataToPool(ChunkData chunkData)
    {
        chunkData.Reset();
        _chunkDataPool.Add(chunkData);
    }
    
    /// <summary>
    /// Creates a new ChunkData instance.
    /// </summary>
    private ChunkData CreateNewChunkData()
    {
        return new ChunkData();
    }
    
    /// <summary>
    /// Rents a grid array from the pool.
    /// </summary>
    private int[] RentGridFromPool()
    {
        if (_gridPool.Count > 0)
        {
            var grid = _gridPool[0];
            _gridPool.RemoveAt(0);
            return grid;
        }
        return new int[ChunkWidth * ChunkHeight];
    }
    
    /// <summary>
    /// Returns a grid array to the pool.
    /// </summary>
    private void ReturnGridToPool(int[] grid)
    {
        Array.Clear(grid, 0, grid.Length);
        _gridPool.Add(grid);
    }
    
    #endregion
    
    #region Public API
    
    /// <summary>
    /// Gets an active chunk by ID.
    /// </summary>
    public ChunkData? GetChunk(int chunkId)
    {
        return _activeChunks.TryGetValue(chunkId, out var chunk) ? chunk : null;
    }
    
    /// <summary>
    /// Gets the current era type.
    /// </summary>
    public EraType GetCurrentEra() => _currentEra;
    
    /// <summary>
    /// Gets the number of active chunks.
    /// </summary>
    public int GetActiveChunkCount() => _activeChunks.Count;
    
    /// <summary>
    /// Forces regeneration of all chunks (used for testing/debugging).
    /// </summary>
    public void ForceRegenerate()
    {
        ClearAllChunks();
        _nextChunkId = 0;
        RegenerateChunksForNewEra(_currentEra);
    }
    
    #endregion
}

/// <summary>
/// Data container for a single chunk's generation data.
/// Holds all 9 layers of tilemap information.
/// </summary>
public class ChunkData
{
    public int ChunkId { get; set; }
    public EraType Era { get; set; }
    public Vector2 Position { get; set; }
    public int[,,]? GridLayers { get; set; }
    public bool IsValid { get; set; }
    public float WalkableAreaRatio { get; set; }
    
    // Cached spawn points for quick access
    public List<Vector2I> EnemySpawnPoints { get; set; } = new();
    public List<Vector2I> ItemSpawnPoints { get; set; } = new();
    public List<Vector2I> TrapPositions { get; set; } = new();
    public List<Vector2I> SecretLocations { get; set; } = new();
    
    /// <summary>
    /// Resets the chunk data for reuse in object pooling.
    /// </summary>
    public void Reset()
    {
        ChunkId = -1;
        Era = EraType.AncientPasture;
        Position = Vector2.Zero;
        GridLayers = null;
        IsValid = false;
        WalkableAreaRatio = 0f;
        EnemySpawnPoints.Clear();
        ItemSpawnPoints.Clear();
        TrapPositions.Clear();
        SecretLocations.Clear();
    }
    
    /// <summary>
    /// Extracts spawn points from grid layers for entity instantiation.
    /// </summary>
    public void ExtractSpawnPoints()
    {
        if (GridLayers == null) return;
        
        int width = GridLayers.GetLength(1);
        int height = GridLayers.GetLength(2);
        
        for (int y = 0; y < height; y++)
        {
            for (int x = 0; x < width; x++)
            {
                // Extract enemy spawns
                if (GridLayers[TileMapLayer.Enemies, x, y] > 0)
                {
                    EnemySpawnPoints.Add(new Vector2I(x, y));
                }
                
                // Extract item spawns
                if (GridLayers[TileMapLayer.Items, x, y] > 0)
                {
                    ItemSpawnPoints.Add(new Vector2I(x, y));
                }
                
                // Extract traps
                if (GridLayers[TileMapLayer.Traps, x, y] > 0)
                {
                    TrapPositions.Add(new Vector2I(x, y));
                }
                
                // Extract secrets
                if (GridLayers[TileMapLayer.Secrets, x, y] > 0)
                {
                    SecretLocations.Add(new Vector2I(x, y));
                }
            }
        }
    }
}
