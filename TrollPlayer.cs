using Godot;
using System;

/// <summary>
/// Основной контроллер Тролля для сайд-скроллера.
/// Реализует базовую машину состояний и физику движения.
/// </summary>
public partial class TrollPlayer : CharacterBody2D
{
    private static readonly StringName MoveLeftAction = new("move_left");
    private static readonly StringName MoveRightAction = new("move_right");
    private static readonly StringName JumpAction = new("jump");

    [Export] public float Speed { get; set; } = 350.0f;
    [Export] public float JumpForce { get; set; } = -500.0f;
    [Export] public int MaxHealth { get; set; } = 100;
    [Export] public Camera2D? FollowCamera { get; set; }
    [Export] public float CameraYOffset { get; set; } = 0.0f;
    [Export] public float CameraMinY { get; set; } = -200.0f;
    [Export] public float CameraMaxY { get; set; } = 800.0f;

    private PlayerState _currentState = PlayerState.Idle;
    private readonly float _gravity;
    private int _currentHealth;

    public TrollPlayer()
    {
        _gravity = ProjectSettings.GetSetting("physics/2d/default_gravity").AsSingle();
    }

    public override void _Ready()
    {
        _currentHealth = MaxHealth;
        EventBus.EmitPlayerHealthChanged(_currentHealth, MaxHealth);
    }

    public override void _PhysicsProcess(double delta)
    {
        Vector2 velocity = Velocity;

        if (!IsOnFloor())
        {
            velocity.Y += _gravity * (float)delta;
            _currentState = velocity.Y > 0.0f ? PlayerState.Fall : PlayerState.Jump;
        }

        float direction = Input.GetAxis(MoveLeftAction, MoveRightAction);
        if (direction != 0.0f)
        {
            velocity.X = direction * Speed;
        }
        else
        {
            velocity.X = Mathf.MoveToward(velocity.X, 0.0f, Speed);
        }

        if (Input.IsActionJustPressed(JumpAction) && IsOnFloor())
        {
            velocity.Y = JumpForce;
            _currentState = PlayerState.Jump;
            EventBus.EmitSfxJump();
        }

        if (IsOnFloor())
        {
            _currentState = Mathf.Abs(direction) > 0.1f ? PlayerState.Run : PlayerState.Idle;
        }

        Velocity = velocity;
        MoveAndSlide();
        UpdateCameraFollow();
    }

    public void TakeDamage(int amount)
    {
        _currentHealth = Mathf.Max(0, _currentHealth - amount);
        EventBus.EmitPlayerHealthChanged(_currentHealth, MaxHealth);
        EventBus.EmitSfxHit();

        if (_currentHealth == 0)
        {
            EventBus.EmitPlayerDied();
        }
    }

    public PlayerState GetCurrentState()
    {
        return _currentState;
    }

    public void NotifyCollectSfx()
    {
        EventBus.EmitSfxCollect();
    }

    public void RespawnAt(Vector2 worldPosition)
    {
        GlobalPosition = worldPosition;
        Velocity = Vector2.Zero;
        _currentHealth = MaxHealth;
        _currentState = PlayerState.Idle;
        EventBus.EmitPlayerHealthChanged(_currentHealth, MaxHealth);
    }

    private void UpdateCameraFollow()
    {
        if (FollowCamera == null)
        {
            return;
        }

        Vector2 cameraPosition = FollowCamera.GlobalPosition;
        cameraPosition.X = GlobalPosition.X;
        cameraPosition.Y = Mathf.Clamp(GlobalPosition.Y + CameraYOffset, CameraMinY, CameraMaxY);
        FollowCamera.GlobalPosition = cameraPosition;
    }
}
