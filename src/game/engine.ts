import { Entity, GameState, Player, Vector2, Particle, LevelTheme } from './types';
import { InputHandler } from './input';
import { SaveManager } from './saveManager';
import { PlayerController } from './entities/Player';
import { Renderer } from './systems/Renderer';
import { LevelGenerator } from './systems/LevelGenerator';
import { Physics } from './systems/Physics';
import { ParticleSystem } from './systems/ParticleSystem';

const TILE_SIZE = 48;

export class GameEngine {
  private canvas: HTMLCanvasElement;
  private ctx: CanvasRenderingContext2D;
  public state: GameState;
  private onStateChange: (state: GameState) => void;
  private running: boolean = false;
  public lastTime: number = 0;
  private autoSaveInterval: number | null = null;
  private currentSlot: number = 1;
  
  public input: InputHandler;
  public debugLog: string[] = [];
  private playerController: PlayerController;
  private renderer: Renderer;
  private levelGenerator: LevelGenerator;
  private particleSystem: ParticleSystem;

  public log(msg: string) {
      this.debugLog.unshift(`[${(performance.now() / 1000).toFixed(2)}] ${msg}`);
      if (this.debugLog.length > 20) this.debugLog.pop();
  }

  constructor(canvas: HTMLCanvasElement, onStateChange: (state: GameState) => void) {
    this.canvas = canvas;
    this.ctx = canvas.getContext('2d')!;
    this.onStateChange = onStateChange;
    this.input = new InputHandler();
    this.playerController = new PlayerController(this);
    this.renderer = new Renderer(canvas);
    this.levelGenerator = new LevelGenerator();
    this.particleSystem = new ParticleSystem();
    
    // Initial State
    this.state = this.createInitialState();

    // Resize Listener
    window.addEventListener('resize', () => this.renderer.handleResize());
    this.renderer.handleResize();
  }

  public cleanup() {
    this.stop();
    this.input.cleanup();
    // window.removeEventListener('resize', ... ); // Anonymous function hard to remove, but component unmount usually handles canvas removal. 
    // Ideally store the bound function.
  }

  private createInitialState(): GameState {
    return {
      status: 'playing',
      player: {
        id: 'player',
        type: 'player',
        pos: { x: 5, y: 5 },
        size: 1.0,
        color: '#10b981',
        sprite: '👹',
        hp: 20,
        maxHp: 20,
        cheese: 0,
        goats: 0,
        maxSize: 3.0,
        minSize: 0.5,
        isSolid: true,
        iframes: 0,
        attackCooldown: 0,
        facing: 'right',
        aimDir: { x: 1, y: 0 },
        strength: 1.0
      },
      entities: [],
      projectiles: [],
      level: {
        chapter: 1,
        stage: 1,
        era: 'Medieval Era',
        theme: 'medieval',
        isHub: true // Start at Hub
      },
      camera: { x: 0, y: 0 },
      screenShake: 0,
      particles: [],
      message: "Welcome to the Troll's Lair"
    };
  }

  public start(slot: number = 1) {
    if (this.running) return;
    this.running = true;
    this.currentSlot = slot;
    this.lastTime = performance.now();
    
    // Auto-save every 30 seconds
    this.autoSaveInterval = window.setInterval(() => {
        if (this.state.status === 'playing') {
            this.saveGame(this.currentSlot);
            // Subtle notification
            const oldMsg = this.state.message;
            this.state.message = "Auto-saving...";
            setTimeout(() => {
                if (this.state.message === "Auto-saving...") {
                    this.state.message = oldMsg;
                }
            }, 1000);
        }
    }, 30000);

    this.generateLevel();
    requestAnimationFrame(this.loop);
  }

  public stop() {
    this.running = false;
    if (this.autoSaveInterval) {
        clearInterval(this.autoSaveInterval);
        this.autoSaveInterval = null;
    }
  }

  public restart() {
    // Preserve persistent stats (Goats, Upgrades)
    const oldPlayer = this.state.player;
    this.state = this.createInitialState();
    this.state.player.goats = oldPlayer.goats;
    this.state.player.maxHp = oldPlayer.maxHp;
    this.state.player.strength = oldPlayer.strength;
    // Reset current HP to max
    this.state.player.hp = this.state.player.maxHp!;
    
    this.generateLevel();
    this.state.status = 'playing';
    this.lastTime = performance.now(); // Reset time to avoid huge dt
  }

  private loop = (time: number) => {
    if (!this.running) return;
    
    try {
        // Cap dt to 0.1s (100ms) to prevent huge jumps on lag/tab switch
        let dt = (time - this.lastTime) / 1000;
        if (isNaN(dt) || !isFinite(dt)) dt = 0; // Safety check
        if (dt > 0.1) dt = 0.1; 
        
        this.lastTime = time;

        this.update(dt);
        this.renderer.render(this.state);
        this.onStateChange(this.state);

        requestAnimationFrame(this.loop);
    } catch (e: any) {
        console.error("Game Loop Error:", e);
        this.running = false;
        this.state.message = `CRITICAL ERROR: ${e.message}`;
        this.renderer.render(this.state); // Try to render the error message
        this.onStateChange(this.state);
    }
  };

  public togglePause() {
    if (this.state.status === 'playing') {
      this.state.status = 'paused';
    } else if (this.state.status === 'paused') {
      this.state.status = 'playing';
      this.lastTime = performance.now(); // Reset time to avoid huge dt
    }
    this.onStateChange({ ...this.state }); // Force update
  }

  public saveGame(slot: number) {
    SaveManager.saveGame(slot, this.state);
    this.state.message = `Game Saved to Slot ${slot}`;
    setTimeout(() => this.state.message = undefined, 2000);
  }

  public loadGame(slot: number) {
    const data = SaveManager.loadGame(slot);
    if (data) {
      // Validate loaded data
      if (!data.player || !data.level || isNaN(data.player.hp)) {
          console.error("Corrupted save data found in slot", slot);
          this.state.message = "Save Corrupted! Starting New Game...";
          return; // Fallback to initial state
      }

      this.state.player = { ...this.state.player, ...data.player }; // Merge to ensure new props exist
      this.state.level = { ...this.state.level, ...data.level };
      this.state.status = 'playing';
      
      this.generateLevel(); // Regenerate level based on loaded data
      this.state.message = "Game Loaded!";
      setTimeout(() => this.state.message = undefined, 2000);
    }
  }

  private update(dt: number) {
    if (this.state.status !== 'playing') return;
    
    // Update Player via Controller
    this.playerController.update(dt);

    this.updateEntities(dt);
    this.updateProjectiles(dt);
    this.particleSystem.update(this.state, dt);
    this.updateCamera();
    this.checkCollisions();
  }

  // Moved to PlayerController
  // private handlePlayerInput(dt: number) { ... }
  // private performAttack() { ... }

  public interactWithMerchant(merchant: Entity) {
      const player = this.state.player;
      const cost = merchant.cost || 5;
      
      if (player.goats >= cost) {
          player.goats -= cost;
          // Random buff
          const buff = Math.random();
          if (buff > 0.5) {
              player.hp = Math.min(player.hp + 10, player.maxHp || 20);
              this.state.message = "Purchased: Healing Potion!";
          } else {
              player.size = Math.min(player.size + 0.5, player.maxSize);
              this.state.message = "Purchased: Growth Elixir!";
          }
      } else {
          this.state.message = `Merchant: "Need ${cost} Goats!"`;
      }
      setTimeout(() => this.state.message = undefined, 1500);
  }

  public interactWithShrine(shrine: Entity) {
      const player = this.state.player;
      if (!shrine.cost || !shrine.upgradeType) return;

      if (player.goats >= shrine.cost) {
          player.goats -= shrine.cost;
          
          if (shrine.upgradeType === 'maxHp') {
              player.maxHp = (player.maxHp || 20) + 5;
              player.hp = player.maxHp;
              this.state.message = "MAX HP UPGRADED!";
          } else if (shrine.upgradeType === 'strength') {
              player.strength = (player.strength || 1) + 0.2;
              this.state.message = "STRENGTH UPGRADED!";
          }
          
          // Increase cost for next time
          shrine.cost = Math.ceil(shrine.cost * 1.5);
          
          // Particles
          this.createExplosion(shrine.pos, '#fbbf24', 20);
      } else {
          this.state.message = `Need ${shrine.cost} Goats!`;
      }
      setTimeout(() => this.state.message = undefined, 1500);
  }

  public damageEntity(entity: Entity, amount: number) {
    if (!entity.hp) return;
    entity.hp -= amount;
    entity.hitTimer = 0.2; // Flash for 0.2s
    
    // Knockback
    const dx = entity.pos.x - this.state.player.pos.x;
    const dy = entity.pos.y - this.state.player.pos.y;
    const len = Math.sqrt(dx*dx + dy*dy) || 1;
    entity.pos.x += (dx/len) * 0.5;
    entity.pos.y += (dy/len) * 0.5;

    // Blood particles
    this.createExplosion(entity.pos, '#ef4444', 3);

    if (entity.hp <= 0) {
      this.killEntity(entity);
    }
  }

  public createExplosion(pos: Vector2, color: string, count: number) {
      this.particleSystem.createExplosion(this.state, pos, color, count);
  }

  private killEntity(entity: Entity) {
    if (entity.type === 'goat') {
      // Steal goat (Currency)
      this.state.player.goats++;
      this.state.message = "+1 Goat!";
      setTimeout(() => this.state.message = undefined, 1000);
      
      // Drop cheese (Consumable)
      this.state.entities.push({
        id: Math.random().toString(),
        type: 'cheese',
        pos: { ...entity.pos },
        size: 0.5,
        color: '#fbbf24',
        sprite: '🧀',
        isSolid: false
      });
    }
    this.state.entities = this.state.entities.filter(e => e.id !== entity.id);
  }

  public checkWallCollision(entity: Entity): boolean {
      return Physics.checkWallCollision(entity, this.state.entities);
  }

  private updateEntities(dt: number) {
    const player = this.state.player;

    // Player iframes
    if (player.iframes > 0) player.iframes -= dt;

    this.state.entities.forEach(entity => {
      if (entity.hitTimer && entity.hitTimer > 0) {
          entity.hitTimer -= dt;
      }

      if (entity.type === 'peasant' || entity.type === 'metalist' || entity.type === 'boss_head' || entity.type === 'knight' || entity.type === 'archer' || entity.type === 'thief' || entity.type === 'mage') {
        const dx = player.pos.x - entity.pos.x;
        const dy = player.pos.y - entity.pos.y;
        const dist = Math.sqrt(dx*dx + dy*dy);
        
        // AI Logic
        if (dist < 12) { // Aggro range
          
          if (entity.type === 'metalist' && dist > 4 && Math.random() < 0.02) {
            // Metalist shoots music notes
            this.spawnProjectile(entity.pos, { x: dx/dist, y: dy/dist });
          } else if (entity.type === 'archer' && dist > 3 && Math.random() < 0.03) {
            // Archer shoots arrows
            this.spawnProjectile(entity.pos, { x: dx/dist, y: dy/dist }, '🏹', '#22c55e');
          } else if (entity.type === 'mage' && dist > 4 && Math.random() < 0.025) {
            // Mage shoots magic missiles
            this.spawnProjectile(entity.pos, { x: dx/dist, y: dy/dist }, '🔮', '#8b5cf6');
            // Maybe shoot a spread?
            const angle = Math.atan2(dy, dx);
            this.spawnProjectile(entity.pos, { x: Math.cos(angle + 0.3), y: Math.sin(angle + 0.3) }, '🔮', '#8b5cf6');
            this.spawnProjectile(entity.pos, { x: Math.cos(angle - 0.3), y: Math.sin(angle - 0.3) }, '🔮', '#8b5cf6');
          } else if (entity.type === 'boss_head') {
             // Boss shoots fireballs
             if (Math.random() < 0.05) {
                this.spawnProjectile(entity.pos, { x: dx/dist, y: dy/dist }, '🔥', '#ef4444');
             }
          } else {
            // Move towards player (Peasant/Metalist/Knight/Thief/Mage)
            let speed = 1.5 * dt;
            if (entity.type === 'metalist') speed = 3 * dt;
            else if (entity.type === 'knight') speed = 0.8 * dt;
            else if (entity.type === 'thief') speed = 4.5 * dt; // Fast melee
            else if (entity.type === 'mage') speed = 1.0 * dt; // Slow ranged
            
            // Archer tries to keep distance
            if (entity.type === 'archer' || entity.type === 'mage') {
                if (dist < 4) {
                    speed = -2.0 * dt; // Run away
                } else if (dist > 7) {
                    speed = 2.0 * dt; // Move closer
                } else {
                    speed = 0; // Stand still to shoot
                }
            }

            if (speed !== 0) {
                const moveX = (dx / dist) * speed;
                const moveY = (dy / dist) * speed;
                
                const nextX = entity.pos.x + moveX;
                const nextY = entity.pos.y + moveY;

                if (!this.checkWallCollision({ ...entity, pos: { x: nextX, y: entity.pos.y } })) {
                  entity.pos.x = nextX;
                }
                if (!this.checkWallCollision({ ...entity, pos: { x: entity.pos.x, y: nextY } })) {
                  entity.pos.y = nextY;
                }
            }
          }

          // Melee Attack player
          if (dist < 1.0 && player.iframes <= 0) {
            const damage = entity.type === 'knight' ? 3 : entity.type === 'boss_head' ? 5 : entity.type === 'thief' ? 2 : 1;
            this.damagePlayer(damage);
            this.log(`Hit by ${entity.type} (Melee)`);
          }
        }
      }
    });
  }

  private spawnProjectile(pos: Vector2, dir: Vector2, sprite: string = '🎵', color: string = '#a855f7') {
    this.state.projectiles.push({
      id: Math.random().toString(),
      type: 'projectile',
      pos: { ...pos },
      velocity: { x: dir.x * 6, y: dir.y * 6 },
      size: 0.5,
      color: color,
      sprite: sprite,
      isSolid: false,
      life: 3 // seconds
    });
  }

  private updateProjectiles(dt: number) {
    const player = this.state.player;
    
    this.state.projectiles.forEach(proj => {
      if (!proj.velocity) return;
      proj.pos.x += proj.velocity.x * dt;
      proj.pos.y += proj.velocity.y * dt;
      
      if (proj.life !== undefined) {
          proj.life -= dt;
          if (proj.life <= 0) proj.hp = 0;
      }
      
      // Check collision with player
      const dx = player.pos.x - proj.pos.x;
      const dy = player.pos.y - proj.pos.y;
      const dist = Math.sqrt(dx*dx + dy*dy);
      
      if (dist < (player.size + proj.size)/2 && player.iframes <= 0) {
        this.damagePlayer(2);
        this.log(`Hit by projectile from ${proj.type}`);
        proj.hp = 0; // Destroy projectile
      }

      // Check collision with walls
      if (this.checkWallCollision(proj)) {
        proj.hp = 0;
      }
    });

    this.state.projectiles = this.state.projectiles.filter(p => (p.hp === undefined || p.hp !== 0));
  }

  private damagePlayer(amount: number) {
    const player = this.state.player;
    player.hp -= amount;
    player.iframes = 1.0;
    
    // Shrink on damage (User request: "high damage... decreases size")
    if (amount >= 2 && player.size > player.minSize) {
      player.size = Math.max(player.minSize, player.size - 0.5);
      this.state.message = "You shrunk!";
      setTimeout(() => this.state.message = undefined, 2000);
      
      // Spawn particles
      for (let i = 0; i < 10; i++) {
        this.state.particles.push({
          id: Math.random().toString(),
          pos: { ...player.pos },
          velocity: { x: (Math.random() - 0.5) * 5, y: (Math.random() - 0.5) * 5 },
          life: 0.5,
          color: '#10b981',
          size: 0.2
        });
      }
    }

    if (player.hp <= 0) {
      this.handleGameOver();
    }
  }

  private handleGameOver() {
      this.state.status = 'game_over';
      // Death Penalty: Lose 50% of unspent goats
      const lostGoats = Math.floor(this.state.player.goats * 0.5);
      this.state.player.goats -= lostGoats;
      this.state.message = `YOU DIED! Lost ${lostGoats} Goats.`;
      
      this.saveGame(this.currentSlot); // Save the loss
  }

  private checkCollisions() {
    const player = this.state.player;
    
    // Check items
    this.state.entities.forEach(entity => {
      if (entity.type === 'cheese') {
        const dx = player.pos.x - entity.pos.x;
        const dy = player.pos.y - entity.pos.y;
        const dist = Math.sqrt(dx*dx + dy*dy);
        
        if (dist < (player.size + entity.size) / 2) {
          this.collectCheese(entity);
        }
      } else if (entity.type === 'portal') {
         const dx = player.pos.x - entity.pos.x;
        const dy = player.pos.y - entity.pos.y;
        const dist = Math.sqrt(dx*dx + dy*dy);
        
        if (dist < (player.size + entity.size) / 2) {
          this.nextLevel();
        }
      }
    });
  }

  private collectCheese(cheese: Entity) {
    const player = this.state.player;
    player.cheese++;
    this.state.entities = this.state.entities.filter(e => e.id !== cheese.id);

    // Heal or Grow logic
    if (player.hp < player.maxHp) {
      player.hp = Math.min(player.maxHp, player.hp + 5);
      this.state.message = "Healed!";
    } else {
      if (player.size < player.maxSize) {
        player.size = Math.min(player.maxSize, player.size + 0.2);
        this.state.message = "Grew Bigger!";
      } else {
        this.state.message = "Max Size!";
      }
    }
    
    // Check for stuck (overlap with walls) and destroy them if big enough
    this.checkUnstuck();
    
    setTimeout(() => this.state.message = undefined, 1000);
  }

  private checkUnstuck() {
      const player = this.state.player;
      const margin = 0.1;
      const pLeft = player.pos.x - (player.size / 2) + margin;
      const pRight = player.pos.x + (player.size / 2) - margin;
      const pTop = player.pos.y - (player.size / 2) + margin;
      const pBottom = player.pos.y + (player.size / 2) - margin;

      this.state.entities = this.state.entities.filter(entity => {
          if (!entity.isSolid || entity.type === 'player') return true;
          
          const eLeft = entity.pos.x - (entity.size / 2);
          const eRight = entity.pos.x + (entity.size / 2);
          const eTop = entity.pos.y - (entity.size / 2);
          const eBottom = entity.pos.y + (entity.size / 2);

          // Check overlap
          if (pLeft < eRight && pRight > eLeft && pTop < eBottom && pBottom > eTop) {
              // If it's a wall and we are big, destroy it!
              if (entity.type === 'wall' || entity.type === 'secret_wall') {
                  // Spawn debris
                  for (let i = 0; i < 5; i++) {
                    this.state.particles.push({
                        id: Math.random().toString(),
                        pos: { ...entity.pos },
                        velocity: { x: (Math.random() - 0.5) * 5, y: (Math.random() - 0.5) * 5 },
                        life: 0.5,
                        color: '#78716c',
                        size: 0.2
                    });
                  }
                  return false; // Destroy wall
              }
          }
          return true;
      });
  }


  private updateCamera() {
    // Smooth camera follow
    const targetX = this.state.player.pos.x * TILE_SIZE - this.canvas.width / 2;
    const targetY = this.state.player.pos.y * TILE_SIZE - this.canvas.height / 2;
    
    this.state.camera.x += (targetX - this.state.camera.x) * 0.1;
    this.state.camera.y += (targetY - this.state.camera.y) * 0.1;

    // Screen Shake
    if (this.state.screenShake > 0) {
        const shakeX = (Math.random() - 0.5) * this.state.screenShake * 2;
        const shakeY = (Math.random() - 0.5) * this.state.screenShake * 2;
        this.state.camera.x += shakeX;
        this.state.camera.y += shakeY;
        this.state.screenShake *= 0.9; // Decay
        if (this.state.screenShake < 0.5) this.state.screenShake = 0;
    }
  }




  private nextLevel() {
      this.state.level.stage++;
      this.state.level.isHub = false;
      
      // Check for Era transition or Boss
      if (this.state.level.stage > 10) {
          this.state.level.stage = 1;
          this.state.level.chapter++;
          // Simple Era progression
          if (this.state.level.chapter === 2) {
              this.state.level.era = 'Industrial Era';
              this.state.level.theme = 'industrial';
          } else if (this.state.level.chapter === 3) {
              this.state.level.era = 'Cyberpunk Era';
              this.state.level.theme = 'cyberpunk';
          }
      }

      this.state.status = 'level_transition';
      this.state.message = `Entering Stage ${this.state.level.stage}...`;
      
      setTimeout(() => {
          this.generateLevel();
          this.state.status = 'playing';
          this.state.message = undefined;
          this.saveGame(this.currentSlot);
      }, 1000);
  }

  private generateLevel() {
      this.levelGenerator.generateLevel(this.state);
  }

  public jumpToLevel(chapter: number, stage: number) {
      this.state.level.chapter = chapter;
      this.state.level.stage = stage;
      this.state.level.isHub = false;
      
      if (chapter === 1) {
          this.state.level.era = 'Medieval Era';
          this.state.level.theme = 'medieval';
      } else if (chapter === 2) {
          this.state.level.era = 'Industrial Era';
          this.state.level.theme = 'industrial';
      } else if (chapter >= 3) {
          this.state.level.era = 'Cyberpunk Era';
          this.state.level.theme = 'cyberpunk';
      }

      this.state.status = 'level_transition';
      this.state.message = `Entering Chapter ${chapter}, Stage ${stage}...`;
      
      setTimeout(() => {
          this.generateLevel();
          this.state.status = 'playing';
          this.state.message = undefined;
          this.saveGame(this.currentSlot);
      }, 1000);
  }
}
