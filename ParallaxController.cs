using Godot;

/// <summary>
/// Lightweight parallax controller driven by camera movement.
/// Assign layers in front-to-back order and matching speed multipliers.
/// </summary>
public partial class ParallaxController : Node2D
{
    [Export] public Camera2D? FollowCamera { get; set; }
    [Export] public Node2D[] Layers { get; set; } = System.Array.Empty<Node2D>();
    [Export] public float[] SpeedMultipliers { get; set; } = System.Array.Empty<float>();

    private float _lastCameraX;

    public override void _Ready()
    {
        if (FollowCamera != null)
        {
            _lastCameraX = FollowCamera.GlobalPosition.X;
        }
    }

    public override void _Process(double delta)
    {
        if (FollowCamera == null || Layers.Length == 0)
        {
            return;
        }

        float cameraX = FollowCamera.GlobalPosition.X;
        float deltaX = cameraX - _lastCameraX;
        _lastCameraX = cameraX;

        int count = Layers.Length;
        for (int i = 0; i < count; i++)
        {
            Node2D layer = Layers[i];
            if (layer == null)
            {
                continue;
            }

            float speed = i < SpeedMultipliers.Length ? SpeedMultipliers[i] : 0.5f;
            Vector2 p = layer.Position;
            p.X += deltaX * speed;
            layer.Position = p;
        }
    }
}
