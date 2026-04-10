using Godot;

/// <summary>
/// Shared gameplay enums and data contracts used by C# systems.
/// </summary>
public enum EraType
{
    Ancient = 0,
    Medieval = 1,
    Industrial = 2,
    Cyberpunk = 3
}

public enum PlayerState
{
    Idle = 0,
    Run = 1,
    Jump = 2,
    Fall = 3,
    Attack = 4
}

public readonly struct ChunkData
{
    public readonly int ChunkX;
    public readonly int ChunkY;
    public readonly EraType Era;
    public readonly int[] Tiles;

    public ChunkData(int chunkX, int chunkY, EraType era, int[] tiles)
    {
        ChunkX = chunkX;
        ChunkY = chunkY;
        Era = era;
        Tiles = tiles;
    }
}

/// <summary>
/// Centralized TileMap source/atlas configuration to avoid magic numbers.
/// Update these values to match your TileSet IDs.
/// </summary>
public static class TileMapConfig
{
    public const int EmptyCode = 0;
    public const int BridgeCode = 1;
    public const int HazardCode = 2;

    public const int TerrainSourceId = 0;

    public static readonly Vector2I BridgeAtlasCoords = new(0, 0);
    public static readonly Vector2I HazardAtlasCoords = new(1, 0);

    public static bool TryResolveTile(int tileCode, out int sourceId, out Vector2I atlasCoords)
    {
        sourceId = TerrainSourceId;
        switch (tileCode)
        {
            case BridgeCode:
                atlasCoords = BridgeAtlasCoords;
                return true;
            case HazardCode:
                atlasCoords = HazardAtlasCoords;
                return true;
            default:
                atlasCoords = Vector2I.Zero;
                return false;
        }
    }
}
