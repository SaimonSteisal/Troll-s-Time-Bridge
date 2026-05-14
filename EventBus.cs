using Godot;
using System;

/// <summary>
/// Global Event Bus implemented as an Autoload Node.
/// Enables communication between C# and GDScript via Godot signals.
/// </summary>
public partial class EventBus : Node
{
    [Signal] public delegate void PlayerDiedEventHandler();
    [Signal] public delegate void PlayerHealthChangedEventHandler(int current, int max);
    [Signal] public delegate void EraChangedEventHandler(string newEra);
    [Signal] public delegate void GoatCollectedEventHandler(int totalGoats);
    [Signal] public delegate void SfxJumpEventHandler();
    [Signal] public delegate void SfxHitEventHandler();
    [Signal] public delegate void SfxCollectEventHandler();

    public static EventBus? Instance { get; private set; }

    public override void _EnterTree()
    {
        Instance = this;
        GD.Print("[EventBus] Initialized as Global Autoload");
    }

    public override void _ExitTree()
    {
        if (ReferenceEquals(Instance, this))
        {
            Instance = null;
        }
    }

    public static void EmitPlayerDied()
    {
        Instance?.EmitSignal(SignalName.PlayerDied);
    }

    public static void EmitPlayerHealthChanged(int current, int max)
    {
        Instance?.EmitSignal(SignalName.PlayerHealthChanged, current, max);
    }

    public static void EmitEraChanged(string era)
    {
        Instance?.EmitSignal(SignalName.EraChanged, era);
    }

    public static void EmitGoatCollected(int total)
    {
        Instance?.EmitSignal(SignalName.GoatCollected, total);
    }

    public static void EmitSfxJump()
    {
        Instance?.EmitSignal(SignalName.SfxJump);
    }

    public static void EmitSfxHit()
    {
        Instance?.EmitSignal(SignalName.SfxHit);
    }

    public static void EmitSfxCollect()
    {
        Instance?.EmitSignal(SignalName.SfxCollect);
    }
}
