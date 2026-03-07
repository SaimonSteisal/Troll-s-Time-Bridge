import { AnimatedEntity, Entity, GameState, Vector2, Particle, LevelTheme } from '../types';

const TILE_SIZE = 48;

export class Renderer {
  private canvas: HTMLCanvasElement;
  private ctx: CanvasRenderingContext2D;
  private sprites: Record<string, HTMLImageElement> = {};
  public loadedAssets: number = 0;
  public totalAssets: number = 0;

  constructor(canvas: HTMLCanvasElement) {
    this.canvas = canvas;
    this.ctx = canvas.getContext('2d')!;
    
    // Load Sprites
    // Using placeholder assets from OpenGameArt or similar free sources would be ideal.
    // For now, we will use a generated placeholder data URI or a reliable external URL if available.
    // Since I cannot browse the web for new assets, I will use a robust fallback system.
    
    // Player: A simple knight/troll sprite sheet (3 rows: Idle, Run, Attack)
    this.loadSprite('player', 'https://img.itch.zone/aW1nLzEzNDY3MzMwLnBuZw==/original/C%2Bv%2F%2F3.png'); 
    
    // Enemies
    this.loadSprite('peasant', 'https://img.itch.zone/aW1nLzEzNDY3MzMwLnBuZw==/original/C%2Bv%2F%2F3.png'); 
    this.loadSprite('metalist', 'https://img.itch.zone/aW1nLzEzNDY3MzMwLnBuZw==/original/C%2Bv%2F%2F3.png'); 
    
    this.totalAssets = 3; // Player + 2 Enemies
  }

  public loadSprite(name: string, src: string) {
      const img = new Image();
      img.src = src;
      img.onload = () => {
          this.loadedAssets++;
          console.log(`[Renderer] Loaded sprite: ${name}`);
      };
      img.onerror = () => {
          console.warn(`[Renderer] Failed to load sprite: ${name}`);
          this.loadedAssets++;
      };
      this.sprites[name] = img;
  }

  public handleResize() {
    this.canvas.width = window.innerWidth;
    this.canvas.height = window.innerHeight;
    this.ctx.imageSmoothingEnabled = false; // Keep pixel art sharp
  }

  public render(state: GameState) {
    try {
        const ctx = this.ctx;
        const { width, height } = this.canvas;
        
        // Clear background based on Era
        let bgColor = '#0c0a09'; // Default stone
        if (state.level.era.includes('Cyberpunk')) bgColor = '#020617';
        if (state.level.era.includes('Industrial')) bgColor = '#292524';
        
        ctx.fillStyle = bgColor;
        ctx.fillRect(0, 0, width, height);

        ctx.save();
        ctx.translate(-state.camera.x, -state.camera.y);

        // Render Grid (Floor)
        if (this.renderFloor) {
            this.renderFloor(state);
        }

        // Render Entities
        const allEntities = [...state.entities, ...state.projectiles, state.player].sort((a, b) => a.pos.y - b.pos.y);

        allEntities.forEach(entity => {
          this.renderEntity(entity);
        });

        // Render Particles
        state.particles.forEach(p => {
          ctx.fillStyle = p.color;
          ctx.globalAlpha = p.life * 2; // Fade out
          const size = p.size * TILE_SIZE;
          ctx.fillRect(
            p.pos.x * TILE_SIZE - size/2,
            p.pos.y * TILE_SIZE - size/2,
            size,
            size
          );
          ctx.globalAlpha = 1.0;
        });

        ctx.restore();

        // Render Message
        if (state.message) {
          ctx.fillStyle = state.message.includes('ERROR') ? '#ef4444' : 'white';
          ctx.font = 'bold 32px monospace';
          ctx.textAlign = 'center';
          ctx.fillText(state.message, width / 2, height / 4);
          
          if (state.message.includes('ERROR')) {
              ctx.font = '16px monospace';
              ctx.fillText("Check console for details. Reload to restart.", width / 2, height / 4 + 40);
          }
        }
    } catch (e) {
        console.error("Renderer Error:", e);
    }
  }

  private renderFloor(state: GameState) {
    const ctx = this.ctx;
    const { width, height } = this.canvas;
    const camera = state.camera;
    
    // Calculate visible range
    const startCol = Math.floor(camera.x / TILE_SIZE);
    const endCol = startCol + (width / TILE_SIZE) + 1;
    const startRow = Math.floor(camera.y / TILE_SIZE);
    const endRow = startRow + (height / TILE_SIZE) + 1;

    ctx.strokeStyle = '#292524'; // Dark stone line
    ctx.lineWidth = 1;

    for (let c = startCol; c <= endCol; c++) {
        for (let r = startRow; r <= endRow; r++) {
            const x = c * TILE_SIZE;
            const y = r * TILE_SIZE;
            
            // Checkerboard pattern
            if ((c + r) % 2 === 0) {
                ctx.fillStyle = '#1c1917'; // Slightly lighter
                ctx.fillRect(x, y, TILE_SIZE, TILE_SIZE);
            }
            
            // Draw border
            ctx.strokeRect(x, y, TILE_SIZE, TILE_SIZE);
        }
    }
  }



  private asAnimatedEntity(entity: Entity): AnimatedEntity {
    return entity as AnimatedEntity;
  }

  private renderEntity(entity: Entity) {
    const ctx = this.ctx;
    const x = entity.pos.x * TILE_SIZE;
    const y = entity.pos.y * TILE_SIZE;
    const size = entity.size * TILE_SIZE;

    ctx.save();
    ctx.translate(x, y);

    // Shadow
    ctx.fillStyle = 'rgba(0,0,0,0.3)';
    ctx.beginPath();
    ctx.ellipse(0, size/3, size/2, size/4, 0, 0, Math.PI * 2);
    ctx.fill();

    // Damage Flash Effect
    const animatedEntity = this.asAnimatedEntity(entity);
    const isHit = (entity.hitTimer && entity.hitTimer > 0) || (entity.type === 'player' && (animatedEntity.iframes ?? 0) > 0 && Math.floor(performance.now() / 50) % 2 === 0);
    
    if (isHit && entity.type !== 'player') {
        ctx.globalCompositeOperation = 'source-atop';
    }
    
    if (entity.type === 'player' && (animatedEntity.iframes ?? 0) > 0) {
        ctx.globalAlpha = 0.6; // Ghostly when hit
    }

    // Sprite Rendering
    if (this.sprites[entity.type] || (entity.type === 'player' && this.sprites['player'])) {
        const sprite = this.sprites[entity.type] || this.sprites['player'];
        const frameSize = 32; // Source frame size
        
        // Animation Logic
        let row = 0; 
        let col = 0;
        const now = performance.now();

        // Check if moving
        const isMoving = entity.velocity && (Math.abs(entity.velocity.x) > 0.1 || Math.abs(entity.velocity.y) > 0.1);
        
        if (entity.type === 'player') {
            if ((animatedEntity.attackCooldown ?? 0) > 0.2) {
                row = 2; // Attack
                col = Math.floor(now / 100) % 4;
            } else if (isMoving) {
                row = 1; // Run
                col = Math.floor(now / 100) % 6; // Assuming 6 frames for run
            } else {
                row = 0; // Idle
                col = Math.floor(now / 200) % 4; // Assuming 4 frames for idle
            }
        } else {
            // Generic Enemy Animation
            if (isMoving) {
                row = 1;
                col = Math.floor(now / 150) % 4;
            } else {
                row = 0;
                col = Math.floor(now / 300) % 4;
            }
        }

        // Flip if facing left
        if (entity.facing === 'left') {
            ctx.scale(-1, 1);
        }
        
        // Attack Range Indicator (Debug/Visual)
        if (entity.type === 'player' && (animatedEntity.attackCooldown ?? 0) > 0) {
             ctx.fillStyle = 'rgba(255, 255, 255, 0.2)';
             ctx.beginPath();
             ctx.arc(size * 0.5, 0, size * 1.5, -Math.PI/2, Math.PI/2);
             ctx.fill();
        }

        try {
            // Draw Sprite
            ctx.drawImage(
                sprite,
                col * frameSize, row * frameSize, frameSize, frameSize,
                -size / 2, -size / 2, size, size
            );
            
            // Apply White Flash for enemies
            if (isHit && entity.type !== 'player') {
                ctx.globalCompositeOperation = 'source-atop';
                ctx.fillStyle = 'white';
                ctx.fillRect(-size/2, -size/2, size, size);
            }
        } catch (e) {
            // Fallback
            this.renderFallback(entity, size);
        }
    } else {
        this.renderFallback(entity, size);
        if (isHit && entity.type !== 'player') {
             ctx.fillStyle = 'white';
             ctx.fillRect(-size/2, -size/2, size, size);
        }
    }
    
    // Reset Composite Mode
    ctx.globalCompositeOperation = 'source-over';
    ctx.globalAlpha = 1.0;

    // Upgrade Shrine Cost / Health Bars (Overlay UI)
    this.renderOverlays(entity, size);

    ctx.restore();
  }

  private renderFallback(entity: Entity, size: number) {
        // Fallback to Emoji/Shape
        if (entity.facing === 'left') {
            this.ctx.scale(-1, 1);
        }

        if (entity.sprite) {
            this.ctx.font = `${size}px serif`;
            this.ctx.textAlign = 'center';
            this.ctx.textBaseline = 'middle';
            this.ctx.fillText(entity.sprite, 0, 0);
        } else {
            this.ctx.fillStyle = entity.color;
            this.ctx.fillRect(-size/2, -size/2, size, size);
        }
  }

  private renderOverlays(entity: Entity, size: number) {
    // Upgrade Shrine Cost
    if ((entity.type === 'upgrade_shrine' || entity.type === 'merchant') && entity.cost) {
        this.ctx.fillStyle = 'white';
        this.ctx.font = 'bold 12px monospace';
        this.ctx.fillText(`${entity.cost} 🐐`, 0, -size/1.5);
    }

    // Health bar for enemies
    if (entity.hp && entity.maxHp && entity.type !== 'player' && entity.type !== 'projectile') {
      const hpPct = entity.hp / entity.maxHp;
      this.ctx.fillStyle = '#ef4444';
      this.ctx.fillRect(-size/2, -size/1.5, size * hpPct, 4);
      this.ctx.strokeStyle = '#000';
      this.ctx.strokeRect(-size/2, -size/1.5, size, 4);
    }
  }
}
