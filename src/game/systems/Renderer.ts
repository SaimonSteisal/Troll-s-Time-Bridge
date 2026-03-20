import { Entity, GameState } from '../types';

const TILE_SIZE = 48;
const SPRITE_SIZE = 32;

function buildSpriteDataUri(fill: string, accent: string, glyph: string): string {
  const svg = `
    <svg xmlns="http://www.w3.org/2000/svg" width="${SPRITE_SIZE * 6}" height="${SPRITE_SIZE * 3}" viewBox="0 0 ${SPRITE_SIZE * 6} ${SPRITE_SIZE * 3}">
      <rect width="100%" height="100%" fill="transparent"/>
      ${Array.from({ length: 3 }).map((_, row) =>
        Array.from({ length: 6 }).map((__, col) => {
          const x = col * SPRITE_SIZE;
          const y = row * SPRITE_SIZE;
          const bob = row === 1 ? (col % 2) * 2 : 0;
          const swing = row === 2 ? col % 4 : 0;
          return `
            <g transform="translate(${x}, ${y})">
              <rect x="4" y="${8 + bob}" width="24" height="20" rx="6" fill="${fill}" stroke="${accent}" stroke-width="2"/>
              <circle cx="16" cy="${10 + bob}" r="6" fill="${accent}" />
              <text x="16" y="${22 + bob + swing}" font-size="16" text-anchor="middle">${glyph}</text>
            </g>
          `;
        }).join('')
      ).join('')}
    </svg>
  `.replace(/\s+/g, ' ');

  return `data:image/svg+xml;charset=UTF-8,${encodeURIComponent(svg)}`;
}

export class Renderer {
  private canvas: HTMLCanvasElement;
  private ctx: CanvasRenderingContext2D;
  private sprites: Record<string, HTMLImageElement> = {};
  public loadedAssets = 0;
  public totalAssets = 0;

  constructor(canvas: HTMLCanvasElement) {
    this.canvas = canvas;
    this.ctx = canvas.getContext('2d')!;

    const spriteConfigs = [
      { name: 'player', fill: '#10b981', accent: '#064e3b', glyph: '👹' },
      { name: 'peasant', fill: '#d97706', accent: '#78350f', glyph: '👨‍🌾' },
      { name: 'metalist', fill: '#52525b', accent: '#18181b', glyph: '🎸' },
    ];

    this.totalAssets = spriteConfigs.length;
    spriteConfigs.forEach(({ name, fill, accent, glyph }) => {
      this.loadSprite(name, buildSpriteDataUri(fill, accent, glyph));
    });
  }

  public loadSprite(name: string, src: string): void {
    const img = new Image();
    img.decoding = 'async';
    img.src = src;
    img.onload = () => {
      this.loadedAssets += 1;
      console.log(`[Renderer] Loaded sprite: ${name}`);
    };
    img.onerror = () => {
      console.warn(`[Renderer] Failed to load sprite: ${name}`);
      this.loadedAssets += 1;
    };
    this.sprites[name] = img;
  }

  public handleResize(): void {
    this.canvas.width = window.innerWidth;
    this.canvas.height = window.innerHeight;
    this.ctx.imageSmoothingEnabled = false;
  }

  public render(state: GameState): void {
    try {
      const ctx = this.ctx;
      const { width, height } = this.canvas;

      let bgColor = '#0c0a09';
      if (state.level.era.includes('Cyberpunk')) bgColor = '#020617';
      if (state.level.era.includes('Industrial')) bgColor = '#292524';

      ctx.fillStyle = bgColor;
      ctx.fillRect(0, 0, width, height);

      ctx.save();
      ctx.translate(-state.camera.x, -state.camera.y);

      this.renderFloor(state);

      const allEntities = [...state.entities, ...state.projectiles, state.player].sort((a, b) => a.pos.y - b.pos.y);
      allEntities.forEach((entity) => {
        this.renderEntity(entity);
      });

      state.particles.forEach((particle) => {
        ctx.fillStyle = particle.color;
        ctx.globalAlpha = Math.max(0, Math.min(1, particle.life * 2));
        const size = particle.size * TILE_SIZE;
        ctx.fillRect(
          particle.pos.x * TILE_SIZE - size / 2,
          particle.pos.y * TILE_SIZE - size / 2,
          size,
          size,
        );
        ctx.globalAlpha = 1.0;
      });

      ctx.restore();

      if (state.message) {
        ctx.fillStyle = state.message.includes('ERROR') ? '#ef4444' : 'white';
        ctx.font = 'bold 32px monospace';
        ctx.textAlign = 'center';
        ctx.fillText(state.message, width / 2, height / 4);

        if (state.message.includes('ERROR')) {
          ctx.font = '16px monospace';
          ctx.fillText('Check console for details. Reload to restart.', width / 2, height / 4 + 40);
        }
      }
    } catch (error) {
      console.error('Renderer Error:', error);
    }
  }

  private renderFloor(state: GameState): void {
    const ctx = this.ctx;
    const { width, height } = this.canvas;
    const camera = state.camera;

    const startCol = Math.floor(camera.x / TILE_SIZE);
    const endCol = startCol + width / TILE_SIZE + 1;
    const startRow = Math.floor(camera.y / TILE_SIZE);
    const endRow = startRow + height / TILE_SIZE + 1;

    ctx.strokeStyle = '#292524';
    ctx.lineWidth = 1;

    for (let c = startCol; c <= endCol; c += 1) {
      for (let r = startRow; r <= endRow; r += 1) {
        const x = c * TILE_SIZE;
        const y = r * TILE_SIZE;

        if ((c + r) % 2 === 0) {
          ctx.fillStyle = '#1c1917';
          ctx.fillRect(x, y, TILE_SIZE, TILE_SIZE);
        }

        ctx.strokeRect(x, y, TILE_SIZE, TILE_SIZE);
      }
    }
  }

  private renderEntity(entity: Entity): void {
    const ctx = this.ctx;
    const x = entity.pos.x * TILE_SIZE;
    const y = entity.pos.y * TILE_SIZE;
    const size = entity.size * TILE_SIZE;

    ctx.save();
    ctx.translate(x, y);

    ctx.fillStyle = 'rgba(0,0,0,0.3)';
    ctx.beginPath();
    ctx.ellipse(0, size / 3, size / 2, size / 4, 0, 0, Math.PI * 2);
    ctx.fill();

    const isHit = Boolean(entity.hitTimer && entity.hitTimer > 0)
      || (entity.type === 'player' && 'iframes' in entity && typeof entity.iframes === 'number' && entity.iframes > 0 && Math.floor(performance.now() / 50) % 2 === 0);

    if (entity.type === 'player' && 'iframes' in entity && typeof entity.iframes === 'number' && entity.iframes > 0) {
      ctx.globalAlpha = 0.6;
    }

    const sprite = this.sprites[entity.type] ?? (entity.type === 'player' ? this.sprites.player : undefined);
    if (sprite) {
      let row = 0;
      let col = 0;
      const now = performance.now();
      const isMoving = Boolean(entity.velocity && (Math.abs(entity.velocity.x ?? 0) > 0.1 || Math.abs(entity.velocity.y ?? 0) > 0.1));

      if (entity.type === 'player') {
        const playerAttackCooldown = 'attackCooldown' in entity && typeof entity.attackCooldown === 'number' ? entity.attackCooldown : 0;
        if (playerAttackCooldown > 0.2) {
          row = 2;
          col = Math.floor(now / 100) % 4;
        } else if (isMoving) {
          row = 1;
          col = Math.floor(now / 100) % 6;
        } else {
          row = 0;
          col = Math.floor(now / 200) % 4;
        }
      } else if (isMoving) {
        row = 1;
        col = Math.floor(now / 150) % 4;
      } else {
        row = 0;
        col = Math.floor(now / 300) % 4;
      }

      if (entity.facing === 'left') {
        ctx.scale(-1, 1);
      }

      if (entity.type === 'player' && 'attackCooldown' in entity && typeof entity.attackCooldown === 'number' && entity.attackCooldown > 0) {
        ctx.fillStyle = 'rgba(255,255,255,0.2)';
        ctx.beginPath();
        ctx.arc(size * 0.5, 0, size * 1.5, -Math.PI / 2, Math.PI / 2);
        ctx.fill();
      }

      try {
        ctx.drawImage(
          sprite,
          col * SPRITE_SIZE, row * SPRITE_SIZE, SPRITE_SIZE, SPRITE_SIZE,
          -size / 2, -size / 2, size, size,
        );

        if (isHit && entity.type !== 'player') {
          ctx.globalCompositeOperation = 'source-atop';
          ctx.fillStyle = 'white';
          ctx.fillRect(-size / 2, -size / 2, size, size);
        }
      } catch {
        this.renderFallback(entity, size);
      }
    } else {
      this.renderFallback(entity, size);
    }

    ctx.globalCompositeOperation = 'source-over';
    ctx.globalAlpha = 1.0;
    this.renderOverlays(entity, size);
    ctx.restore();
  }

  private renderFallback(entity: Entity, size: number): void {
    if (entity.facing === 'left') {
      this.ctx.scale(-1, 1);
    }

    if (entity.sprite) {
      this.ctx.font = `${size}px serif`;
      this.ctx.textAlign = 'center';
      this.ctx.textBaseline = 'middle';
      this.ctx.fillText(entity.sprite, 0, 0);
      return;
    }

    this.ctx.fillStyle = entity.color;
    this.ctx.fillRect(-size / 2, -size / 2, size, size);
  }

  private renderOverlays(entity: Entity, size: number): void {
    if ((entity.type === 'upgrade_shrine' || entity.type === 'merchant') && entity.cost) {
      this.ctx.fillStyle = 'white';
      this.ctx.font = 'bold 12px monospace';
      this.ctx.fillText(`${entity.cost} 🐐`, 0, -size / 1.5);
    }

    if (entity.hp && entity.maxHp && entity.type !== 'player' && entity.type !== 'projectile') {
      const hpPct = entity.hp / entity.maxHp;
      this.ctx.fillStyle = '#ef4444';
      this.ctx.fillRect(-size / 2, -size / 1.5, size * hpPct, 4);
      this.ctx.strokeStyle = '#000';
      this.ctx.strokeRect(-size / 2, -size / 1.5, size, 4);
    }
  }
}
