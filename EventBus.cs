using Godot;
using System;

/// <summary>
/// Global Event Bus implemented as an Autoload Node.
/// Enables communication between C# and GDScript via Godot signals.
/// </summary>
public partial class EventBus : Node
{
    // Signals for interaction with GDScript and other systems.
    // In GDScript, signal names will appear in snake_case (player_died, era_changed).
    
    [Signal] public delegate void PlayerDiedEventHandler();
    [Signal] public delegate void PlayerHealthChangedEventHandler(int current, int max);
    [Signal] public delegate void EraChangedEventHandler(string newEra);
    [Signal] public delegate void GoatCollectedEventHandler(int totalGoats);

    // Static reference for quick access from C# code without GetNode.
    public static EventBus Instance { get; private set; } = null!;

    public override void _EnterTree()
    {
        // Store reference when added to scene tree (via Autoload).
        Instance = this;
        GD.Print("[EventBus] Initialized as Global Autoload");
    }

    // --- Wrapper methods for convenient calling from C# ---

    public static void EmitPlayerDied()
    {
        if (Instance != null)
            Instance.EmitSignal(SignalName.PlayerDied);
    }

    public static void EmitPlayerHealthChanged(int current, int max)
    {
        if (Instance != null)
            Instance.EmitSignal(SignalName.PlayerHealthChanged, current, max);
    }

    public static void EmitEraChanged(string era)
    {
        if (Instance != null)
            Instance.EmitSignal(SignalName.EraChanged, era);
    }

    public static void EmitGoatCollected(int total)
    {
        if (Instance != null)
            Instance.EmitSignal(SignalName.GoatCollected, total);
    }
}
