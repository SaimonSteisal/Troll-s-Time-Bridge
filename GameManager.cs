using Godot;

/// <summary>
/// Handles death/respawn loop via EventBus without direct manager lookups.
/// Add as Autoload or root-level scene node.
/// </summary>
public partial class GameManager : Node
{
    [Export] public TrollPlayer? Player { get; set; }
    [Export] public Marker2D? RespawnPoint { get; set; }
    [Export] public float RespawnDelaySeconds { get; set; } = 1.5f;
    [Export] public bool ReloadSceneOnDeath { get; set; } = false;

    private bool _isRespawning;

    public override void _Ready()
    {
        if (EventBus.Instance != null)
        {
            EventBus.Instance.PlayerDied += OnPlayerDied;
        }
    }

    public override void _ExitTree()
    {
        if (EventBus.Instance != null)
        {
            EventBus.Instance.PlayerDied -= OnPlayerDied;
        }
    }

    private async void OnPlayerDied()
    {
        if (_isRespawning)
        {
            return;
        }

        _isRespawning = true;
        await ToSignal(GetTree().CreateTimer(RespawnDelaySeconds), SceneTreeTimer.SignalName.Timeout);

        if (ReloadSceneOnDeath)
        {
            _ = GetTree().ReloadCurrentScene();
            _isRespawning = false;
            return;
        }

        if (Player != null)
        {
            Vector2 targetPosition = RespawnPoint != null ? RespawnPoint.GlobalPosition : Player.GlobalPosition;
            Player.RespawnAt(targetPosition);
        }

        _isRespawning = false;
    }
}
