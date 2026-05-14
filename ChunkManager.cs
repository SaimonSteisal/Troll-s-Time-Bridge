using Godot;
using System;
using System.Collections.Generic;

/// <summary>
/// Менеджер чанков для процедурной генерации мира.
/// Использует пул одномерных массивов для оптимизации памяти.
/// </summary>
public partial class ChunkManager : Node2D
{
    private const int ChunkWidth = 16;
    private const int ChunkHeight = 16;
    private const int PoolSize = 10;
    private const int MinBridgeY = 4;
    private const int MaxBridgeY = ChunkHeight - 3;
    private static readonly StringName DamageCustomDataKey = new("damage");

    private readonly List<int[]> _gridPool = new();
    private EraType _currentEra = EraType.Ancient;
    private int _lastBridgeY = ChunkHeight / 2;

    [Export] public TileMapLayer? GroundLayer { get; set; }
    [Export] public Node2D? PlayerReference { get; set; }

    public override void _Ready()
    {
        InitializeGridPool();

        if (EventBus.Instance != null)
        {
            EventBus.Instance.EraChanged += OnEraChanged;
        }

        GD.Print("[ChunkManager] Initialized");
    }

    public override void _ExitTree()
    {
        if (EventBus.Instance != null)
        {
            EventBus.Instance.EraChanged -= OnEraChanged;
        }
    }

    private void InitializeGridPool()
    {
        for (int i = 0; i < PoolSize; i++)
        {
            _gridPool.Add(new int[ChunkWidth * ChunkHeight]);
        }
    }

    private int[] RentGridFromPool()
    {
        int count = _gridPool.Count;
        if (count > 0)
        {
            int last = count - 1;
            int[] grid = _gridPool[last];
            _gridPool.RemoveAt(last);
            return grid;
        }

        return new int[ChunkWidth * ChunkHeight];
    }

    private void ReturnGridToPool(int[] grid)
    {
        Array.Clear(grid, 0, grid.Length);
        if (_gridPool.Count < PoolSize * 2)
        {
            _gridPool.Add(grid);
        }
    }

    private void OnEraChanged(string eraName)
    {
        if (Enum.TryParse(eraName, true, out EraType parsed))
        {
            _currentEra = parsed;
        }

        GD.Print($"[ChunkManager] Era changed to: {_currentEra}");
    }

    public ChunkData GenerateChunkData(int chunkX, int chunkY)
    {
        int[] data = RentGridFromPool();

        for (int i = 0; i < data.Length; i++)
        {
            data[i] = TileMapConfig.EmptyCode;
        }

        GenerateContinuousBridge(chunkX, data);

        return new ChunkData(chunkX, chunkY, _currentEra, data);
    }

    public void RenderChunk(in ChunkData chunk)
    {
        if (GroundLayer == null)
        {
            GD.PrintErr("[ChunkManager] GroundLayer is not assigned!");
            ReturnGridToPool(chunk.Tiles);
            return;
        }

        int offsetX = chunk.ChunkX * ChunkWidth;
        int offsetY = chunk.ChunkY * ChunkHeight;
        int[] chunkData = chunk.Tiles;

        for (int i = 0; i < chunkData.Length; i++)
        {
            int tileId = chunkData[i];
            if (tileId == TileMapConfig.EmptyCode)
            {
                continue;
            }

            int x = i % ChunkWidth;
            int y = i / ChunkWidth;
            if (TileMapConfig.TryResolveTile(tileId, out int sourceId, out Vector2I atlasCoords))
            {
                GroundLayer.SetCell(new Vector2I(offsetX + x, offsetY + y), sourceId, atlasCoords);
            }
        }

        ReturnGridToPool(chunkData);
    }

    /// <summary>
    /// Reads tile custom-data damage from the player's foot/world position.
    /// Uses Godot 4.3 TileMapLayer.GetCellTileData API (not deprecated TileMap methods).
    /// </summary>
    public int GetDamageAtWorldPosition(Vector2 worldPosition)
    {
        if (GroundLayer == null)
        {
            return 0;
        }

        Vector2 localPosition = GroundLayer.ToLocal(worldPosition);
        Vector2I cellPosition = GroundLayer.LocalToMap(localPosition);
        TileData? tileData = GroundLayer.GetCellTileData(cellPosition);

        if (tileData == null)
        {
            return 0;
        }

        Variant damageValue = tileData.GetCustomData(DamageCustomDataKey);
        return damageValue.VariantType switch
        {
            Variant.Type.Int => (int)damageValue,
            Variant.Type.Float => Mathf.RoundToInt((float)damageValue),
            _ => 0
        };
    }

    /// <summary>
    /// Guarantees a reachable path through every generated chunk.
    /// Uses a bounded step from previous chunk to avoid impossible gaps/heights.
    /// </summary>
    private void GenerateContinuousBridge(int chunkX, int[] data)
    {
        int stepSelector = Mathf.Abs(chunkX) % 3;
        int verticalStep = stepSelector - 1; // -1, 0, +1
        int bridgeY = Mathf.Clamp(_lastBridgeY + verticalStep, MinBridgeY, MaxBridgeY);
        _lastBridgeY = bridgeY;

        int rowOffset = bridgeY * ChunkWidth;
        for (int x = 0; x < ChunkWidth; x++)
        {
            data[rowOffset + x] = TileMapConfig.BridgeCode;
        }

        // Optional occasional single-tile hazard above the path (never blocks the bridge).
        if ((chunkX & 3) == 0 && bridgeY - 1 >= 0)
        {
            int hazardX = ChunkWidth / 2;
            data[(bridgeY - 1) * ChunkWidth + hazardX] = TileMapConfig.HazardCode;
        }
    }
}
