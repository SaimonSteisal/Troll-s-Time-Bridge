using Godot;
using System;

/// <summary>
/// Основной контроллер Тролля для сайд-скроллера.
/// Реализует базовую машину состояний (State Machine) и физику движения.
/// </summary>
public partial class TrollPlayer : CharacterBody2D
{
    /// <summary>
    /// Возможные состояния игрока.
    /// Используется для контроля анимаций и логики.
    /// </summary>
    public enum PlayerState { Idle, Run, Jump, Fall, Attack }

    [Export] public float Speed { get; set; } = 350.0f;
    [Export] public float JumpForce { get; set; } = -500.0f;

    private PlayerState _currentState = PlayerState.Idle;
    private readonly float _gravity;

    // Ссылка на Animator (опционально, если используется)
    private AnimationPlayer? _animationPlayer;

    public TrollPlayer()
    {
        // Получаем гравитацию из настроек проекта один раз при создании
        _gravity = ProjectSettings.GetSetting("physics/2d/default_gravity").AsSingle();
    }

    public override void _Ready()
    {
        // Попытка найти AnimationPlayer, если он есть на сцене
        _animationPlayer = GetNodeOrNull<AnimationPlayer>("AnimationPlayer");
    }

    public override void _PhysicsProcess(double delta)
    {
        Vector2 velocity = Velocity;

        // 1. Обработка гравитации
        if (!IsOnFloor())
        {
            velocity.Y += _gravity * (float)delta;
            // Определяем состояние в воздухе: прыжок (вверх) или падение (вниз)
            _currentState = velocity.Y > 0 ? PlayerState.Fall : PlayerState.Jump;
        }

        // 2. Ввод и движение по оси X
        float direction = Input.GetAxis("move_left", "move_right");
        
        if (direction != 0)
        {
            velocity.X = direction * Speed;
        }
        else
        {
            // Плавная остановка, если нет ввода
            velocity.X = Mathf.MoveToward(velocity.X, 0, Speed);
        }

        // 3. Прыжок (только если на земле)
        if (Input.IsActionJustPressed("jump") && IsOnFloor())
        {
            velocity.Y = JumpForce;
            _currentState = PlayerState.Jump;
        }

        // Обновляем состояние для наземного движения (если не в воздухе)
        if (IsOnFloor())
        {
            UpdateGroundState(direction);
        }

        Velocity = velocity;
        MoveAndSlide();
    }

    /// <summary>
    /// Обновляет состояние игрока при движении по земле.
    /// </summary>
    /// <param name="direction">Направление ввода (-1, 0, 1)</param>
    private void UpdateGroundState(float direction)
    {
        if (Mathf.Abs(direction) > 0.1f)
            _currentState = PlayerState.Run;
        else
            _currentState = PlayerState.Idle;
    }

    /// <summary>
    /// Пример получения урона с уведомлением через EventBus.
    /// </summary>
    /// <param name="amount">Количество урона</param>
    public void TakeDamage(int amount)
    {
        // Здесь должна быть логика вычитания HP из переменной состояния
        int currentHealth = 50; // Заглушка для примера
        int maxHealth = 100;    // Заглушка для примера
        
        // Уведомляем слушателей об изменении здоровья
        EventBus.EmitPlayerHealthChanged(currentHealth, maxHealth);
        
        GD.Print($"[TrollPlayer] Took {amount} damage. Current HP: {currentHealth}/{maxHealth}");
    }

    /// <summary>
    /// Возвращает текущее состояние игрока.
    /// Полезно для внешних систем (аниматор, UI).
    /// </summary>
    public PlayerState GetCurrentState() => _currentState;
}
