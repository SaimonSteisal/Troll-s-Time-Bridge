using Godot;
using System;

/// <summary>
/// Основной контроллер Тролля для сайд-скроллера.
/// Реализует базовую машину состояний и физику.
/// </summary>
public partial class TrollPlayer : CharacterBody2D
{
    public enum PlayerState { Idle, Run, Jump, Fall, Attack }

    [Export] public float Speed { get; set; } = 350.0f;
    [Export] public float JumpForce { get; set; } = -500.0f;
    [Export] public int MaxHealth { get; set; } = 100;

    private PlayerState _currentState = PlayerState.Idle;
    private int _currentHealth;
    private readonly float _gravity = ProjectSettings.GetSetting("physics/2d/default_gravity").AsSingle();

    // Ссылки на узлы (настраиваются в инспекторе Godot)
    [Export] public AnimatedSprite2D? Sprite { get; set; }
    [Export] public CollisionShape2D? CollisionShape { get; set; }

    public override void _Ready()
    {
        _currentHealth = MaxHealth;
        
        // Подписка на события не требуется здесь, так как игрок сам инициирует события
        
        GD.Print($"[TrollPlayer] Initialized with {_currentHealth}/{MaxHealth} HP");
    }

    public override void _PhysicsProcess(double delta)
    {
        Vector2 velocity = Velocity;

        // 1. Обработка гравитации
        if (!IsOnFloor())
        {
            velocity.Y += _gravity * (float)delta;
            _currentState = velocity.Y > 0 ? PlayerState.Fall : PlayerState.Jump;
        }

        // 2. Ввод и движение
        float direction = Input.GetAxis("move_left", "move_right");
        
        if (direction != 0)
        {
            velocity.X = direction * Speed;
            
            // Разворот спрайта в направлении движения
            if (Sprite != null)
            {
                Sprite.FlipH = direction < 0;
            }
        }
        else
        {
            velocity.X = Mathf.MoveToward(velocity.X, 0, Speed);
        }

        // 3. Прыжок
        if (Input.IsActionJustPressed("jump") && IsOnFloor())
        {
            velocity.Y = JumpForce;
            _currentState = PlayerState.Jump;
        }

        // Обновляем состояние для аниматора (только если на земле)
        if (IsOnFloor())
        {
            UpdateState(direction);
        }

        Velocity = velocity;
        MoveAndSlide();
    }

    /// <summary>
    /// Обновляет текущее состояние игрока на основе ввода.
    /// Вызывается только когда игрок на земле.
    /// </summary>
    private void UpdateState(float direction)
    {
        if (Mathf.Abs(direction) > 0.1f)
            _currentState = PlayerState.Run;
        else
            _currentState = PlayerState.Idle;
    }

    /// <summary>
    /// Обновляет анимацию спрайта на основе текущего состояния.
    /// </summary>
    private void UpdateAnimation()
    {
        if (Sprite == null) return;

        string animation = _currentState switch
        {
            PlayerState.Idle => "idle",
            PlayerState.Run => "run",
            PlayerState.Jump => "jump",
            PlayerState.Fall => "fall",
            PlayerState.Attack => "attack",
            _ => "idle"
        };

        // Проверка наличия анимации перед воспроизведением
        if (Sprite.SpriteFrames.HasAnimation(animation))
        {
            Sprite.Play(animation);
        }
    }

    /// <summary>
    /// Наносит урон игроку и уведомляет EventBus.
    /// </summary>
    /// <param name="amount">Количество урона</param>
    public void TakeDamage(int amount)
    {
        _currentHealth = Mathf.Max(_currentHealth - amount, 0);
        
        // Уведомляем подписчиков через EventBus
        EventBus.EmitPlayerHealthChanged(_currentHealth, MaxHealth);
        
        GD.Print($"[TrollPlayer] Took {amount} damage. HP: {_currentHealth}/{MaxHealth}");

        if (_currentHealth <= 0)
        {
            Die();
        }
        else
        {
            // Здесь можно добавить проигрывание анимации получения урона
            UpdateAnimation();
        }
    }

    /// <summary>
    /// Восстанавливает здоровье игрока.
    /// </summary>
    /// <param name="amount">Количество восстановления</param>
    public void Heal(int amount)
    {
        _currentHealth = Mathf.Min(_currentHealth + amount, MaxHealth);
        EventBus.EmitPlayerHealthChanged(_currentHealth, MaxHealth);
        
        GD.Print($"[TrollPlayer] Healed {amount} HP. Current: {_currentHealth}/{MaxHealth}");
    }

    /// <summary>
    /// Обрабатывает смерть игрока.
    /// </summary>
    private void Die()
    {
        GD.Print("[TrollPlayer] Died!");
        EventBus.EmitPlayerDied();
        
        // Здесь можно добавить логику смерти:
        // - Отключение управления
        // - Проигрывание анимации смерти
        // - Запуск таймера возрождения
        SetPhysicsProcess(false);
        
        if (CollisionShape != null)
        {
            CollisionShape.Disabled = true;
        }
    }

    /// <summary>
    /// Возрождает игрока с полным здоровьем.
    /// </summary>
    public void Respawn()
    {
        _currentHealth = MaxHealth;
        SetPhysicsProcess(true);
        
        if (CollisionShape != null)
        {
            CollisionShape.Disabled = false;
        }
        
        EventBus.EmitPlayerHealthChanged(_currentHealth, MaxHealth);
        GD.Print("[TrollPlayer] Respawned!");
    }

    /// <summary>
    /// Переключает состояние атаки.
    /// </summary>
    public void PerformAttack()
    {
        _currentState = PlayerState.Attack;
        UpdateAnimation();
        
        // Здесь можно добавить хитбокс атаки
        GD.Print("[TrollPlayer] Attacking!");
    }
}
