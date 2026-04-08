using System;

/// <summary>
/// Глобальная шина событий для декуплизации систем игры.
/// Использует стандартные C# события (Action) для максимальной производительности и типобезопасности.
/// Не является узлом Godot (Node), поэтому не требует добавления в сцену.
/// </summary>
public static class EventBus
{
    // События игрока
    public static event Action<int, int>? OnPlayerHealthChanged;
    public static event Action? OnPlayerDied;

    // Эпохи и Мир
    // Используем string для простоты, но можно заменить на enum EraType
    public static event Action<string>? OnEraChanged;
    public static event Action<int>? OnGoatCollected;

    /// <summary>
    /// Вызывает событие изменения здоровья.
    /// </summary>
    /// <param name="current">Текущее здоровье</param>
    /// <param name="max">Максимальное здоровье</param>
    public static void EmitPlayerHealthChanged(int current, int max) 
        => OnPlayerHealthChanged?.Invoke(current, max);

    /// <summary>
    /// Вызывает событие смерти игрока.
    /// </summary>
    public static void EmitPlayerDied() 
        => OnPlayerDied?.Invoke();

    /// <summary>
    /// Вызывает событие смены эпохи.
    /// </summary>
    /// <param name="eraName">Название новой эпохи</param>
    public static void EmitEraChanged(string eraName) 
        => OnEraChanged?.Invoke(eraName);

    /// <summary>
    /// Вызывает событие сбора предмета (козы).
    /// </summary>
    /// <param name="count">Общее количество собранных предметов</param>
    public static void EmitGoatCollected(int count) 
        => OnGoatCollected?.Invoke(count);

    /// <summary>
    /// Очистка всех подписок.
    /// Полезно при смене глобальных состояний или перезапуске уровня, чтобы избежать утечек памяти.
    /// </summary>
    public static void ClearAll()
    {
        OnPlayerHealthChanged = null;
        OnPlayerDied = null;
        OnEraChanged = null;
        OnGoatCollected = null;
    }
}
