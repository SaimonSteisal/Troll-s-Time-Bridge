import { Entity } from '../types';

export class Physics {
  public static checkWallCollision(entity: Entity, entities: Entity[]): boolean {
    if (!entity || !entity.pos || !entities) return false; // Safety check

    const margin = 0.1;
    const left = entity.pos.x - (entity.size / 2) + margin;
    const right = entity.pos.x + (entity.size / 2) - margin;
    const top = entity.pos.y - (entity.size / 2) + margin;
    const bottom = entity.pos.y + (entity.size / 2) - margin;

    // Check against solid entities
    for (const other of entities) {
      if (!other.isSolid) continue;
      if (other.id === entity.id) continue;

      // Special case: Secret walls are passable if entity is small enough
      if (other.type === 'secret_wall') {
        if (entity.size <= 0.8) continue; // Small entities pass through
      }

      const oLeft = other.pos.x - (other.size / 2);
      const oRight = other.pos.x + (other.size / 2);
      const oTop = other.pos.y - (other.size / 2);
      const oBottom = other.pos.y + (other.size / 2);

      if (left < oRight && right > oLeft && top < oBottom && bottom > oTop) {
        return true;
      }
    }
    return false;
  }
}
