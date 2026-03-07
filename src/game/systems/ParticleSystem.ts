import { GameState, Vector2 } from '../types';

export class ParticleSystem {
  public update(state: GameState, dt: number) {
    state.particles.forEach(p => {
      p.pos.x += p.velocity.x * dt;
      p.pos.y += p.velocity.y * dt;
      p.life -= dt;
    });
    state.particles = state.particles.filter(p => p.life > 0);
  }

  public createExplosion(state: GameState, pos: Vector2, color: string, count: number) {
      for (let i = 0; i < count; i++) {
          state.particles.push({
              id: Math.random().toString(),
              pos: { ...pos },
              velocity: { x: (Math.random() - 0.5) * 5, y: (Math.random() - 0.5) * 5 },
              life: 0.5,
              color: color,
              size: 0.2
          });
      }
  }
}
