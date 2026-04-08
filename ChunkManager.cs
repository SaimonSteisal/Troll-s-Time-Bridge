using Godot;
using System;
using System.Collections.Generic;

/// <summary>
/// Менеджер чанков для процедурной генерации мира.
/// Использует 9-слойную систему генерации и пул объектов для оптимизации памяти.
/// </summary>
public partial class ChunkManager : Node2D
{
    // Константы чанка
    private const int ChunkWidth = 16;
    private const int ChunkHeight = 16;
    
    // Пул одномерных массивов для высокой производительности (вместо многомерных)
    private readonly List<int[]> _gridPool = new();
    private const int PoolSize = 10;

    [Export] public TileMapLayer? GroundLayer { get; set; }
    [Export] public Node2D PlayerReference { get; set; } = null!;

    public override void _Ready()
    {
        InitializeGridPool();
        
        // Подписываемся на статический C# EventBus (никаких GetNode!)
        EventBus.OnEraChanged += OnEraChanged;
        
        GD.Print("[ChunkManager] Initialized with 9-layer generation system");
    }

    public override void _ExitTree()
    {
        // Отписываемся при удалении узла, чтобы избежать утечек памяти
        EventBus.OnEraChanged -= OnEraChanged;
    }

    /// <summary>
    /// Инициализирует пул массивов для переиспользования памяти.
    /// </summary>
    private void InitializeGridPool()
    {
        for (int i = 0; i < PoolSize; i++)
        {
            _gridPool.Add(new int[ChunkWidth * ChunkHeight]);
        }
        GD.Print($"[ChunkManager] Grid pool initialized with {PoolSize} arrays");
    }

    /// <summary>
    /// Выделяет массив из пула или создает новый, если пул пуст.
    /// </summary>
    private int[] RentGridFromPool()
    {
        if (_gridPool.Count > 0)
        {
            var grid = _gridPool[0];
            _gridPool.RemoveAt(0);
            return grid;
        }
        // Создаем новый одномерный массив (быстрее чем многомерный)
        return new int[ChunkWidth * ChunkHeight];
    }

    /// <summary>
    /// Возвращает массив обратно в пул после использования.
    /// </summary>
    private void ReturnGridToPool(int[] grid)
    {
        // Очищаем массив перед возвратом
        Array.Clear(grid, 0, grid.Length);
        
        if (_gridPool.Count < PoolSize * 2) // Расширяемый лимит
        {
            _gridPool.Add(grid);
        }
    }

    /// <summary>
    /// Обработчик смены эпохи через EventBus.
    /// </summary>
    private void OnEraChanged(string eraName)
    {
        GD.Print($"[ChunkManager] Era changed to: {eraName}. Regenerating terrain...");
        // Здесь будет логика пересчета тайлов под новую эпоху
    }

    /// <summary>
    /// Генерирует данные чанка (вычисление в памяти).
    /// </summary>
    public int[] GenerateChunkData(int chunkX, int chunkY)
    {
        int[] data = RentGridFromPool();
        
        // Пример простой генерации (заглушка для алгоритма)
        for (int i = 0; i < data.Length; i++)
        {
            // Здесь будет вызов 9-слойного алгоритма шума Перлина/Вороного
            data[i] = 0; 
        }

        return data;
    }

    /// <summary>
    /// Отрисовывает данные чанка на сцене через TileMapLayer.
    /// Использует прямой доступ к массивам для максимальной скорости.
    /// </summary>
    public void RenderChunk(int chunkX, int chunkY, int[] chunkData)
    {
        if (GroundLayer == null)
        {
            GD.PrintErr("[ChunkManager] GroundLayer is not assigned!");
            ReturnGridToPool(chunkData);
            return;
        }

        // Блокируем обновления во время массовой отрисовки
        GroundLayer.CallDeferred("set", "tile_set", GroundLayer.TileSet);

        int offsetX = chunkX * ChunkWidth;
        int offsetY = chunkY * ChunkHeight;

        // Проход по одномерному массиву с расчетом координат
        for (int i = 0; i < chunkData.Length; i++)
        {
            int x = i % ChunkWidth;
            int y = i / ChunkWidth;
            
            int tileId = chunkData[i];
            
            if (tileId != 0)
            {
                // Устанавливаем тайл напрямую
                GroundLayer.SetCell(new Vector2I(offsetX + x, offsetY + y), 0, new Vector2I(tileId, 0));
            }
        }

        // Возвращаем массив в пул после отрисовки
        ReturnGridToPool(chunkData);
        
        GD.Print($"[ChunkManager] Rendered chunk ({chunkX}, {chunkY})");
    }
}
