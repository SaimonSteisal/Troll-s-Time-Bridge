import { GameEngine } from '../engine';
import { Entity, Vector2 } from '../types';

export class PlayerController {
    private engine: GameEngine;

    constructor(engine: GameEngine) {
        this.engine = engine;
    }

    public update(dt: number) {
        this.handleInput(dt);
        this.updateCooldowns(dt);
    }

    private updateCooldowns(dt: number) {
        const player = this.engine.state.player;
        if (player.attackCooldown > 0) {
            player.attackCooldown -= dt;
        }
        if (player.iframes > 0) {
            player.iframes -= dt;
        }
    }

    private handleInput(dt: number) {
        const player = this.engine.state.player;
        const input = this.engine.input.getInput();
        
        // Speed scales inversely with size (bigger = slower but stronger)
        const speed = (6 - player.size) * dt; 
        
        // Pause Toggle
        if (input.pause) {
            if (!this.engine.input.pausePressed) {
                this.engine.togglePause();
                this.engine.input.pausePressed = true;
            }
        } else {
            this.engine.input.pausePressed = false;
        }

        // Update facing and aimDir
        if (input.move.x < -0.1) player.facing = 'left';
        if (input.move.x > 0.1) player.facing = 'right';

        if (input.aim) {
            player.aimDir = { ...input.aim };
            if (input.aim.x < -0.1) player.facing = 'left';
            if (input.aim.x > 0.1) player.facing = 'right';
        } else if (input.move.x !== 0 || input.move.y !== 0) {
            const len = Math.sqrt(input.move.x * input.move.x + input.move.y * input.move.y);
            player.aimDir = {
                x: input.move.x / len,
                y: input.move.y / len
            };
        }

        // Attempt move X
        if (input.move.x !== 0) {
            const nextX = player.pos.x + input.move.x * speed;
            if (!this.engine.checkWallCollision({ ...player, pos: { x: nextX, y: player.pos.y } })) {
                player.pos.x = nextX;
            }
        }

        // Attempt move Y
        if (input.move.y !== 0) {
            const nextY = player.pos.y + input.move.y * speed;
            if (!this.engine.checkWallCollision({ ...player, pos: { x: player.pos.x, y: nextY } })) {
                player.pos.y = nextY;
            }
        }

        // Attack
        if (input.attack && player.attackCooldown <= 0) {
            this.performAttack();
        }
    }

    private performAttack() {
        const player = this.engine.state.player;
        player.attackCooldown = 0.4;
        
        // Create attack effect
        const attackRange = player.size * 1.5;
        const aimDir = player.aimDir || { x: player.facing === 'right' ? 1 : -1, y: 0 };
        
        const attackCenter = {
            x: player.pos.x + aimDir.x * (player.size * 0.5),
            y: player.pos.y + aimDir.y * (player.size * 0.5)
        };

        // Screen Shake on attack
        this.engine.state.screenShake = 5 * player.size;

        // Spawn attack particles (Swipe effect)
        const baseAngle = Math.atan2(aimDir.y, aimDir.x);
        for (let i = 0; i < 10; i++) {
            const angle = baseAngle + (Math.random() - 0.5) * 1.5;
            const speed = 2 + Math.random() * 4;
            this.engine.state.particles.push({
                id: Math.random().toString(),
                pos: { ...player.pos },
                velocity: { x: Math.cos(angle) * speed, y: Math.sin(angle) * speed },
                life: 0.3,
                color: '#fff',
                size: 0.3 * player.size
            });
        }

        // Hit entities
        this.engine.state.entities.forEach(entity => {
            // Wall Destruction (Crushing Blow)
            if (entity.type === 'wall' || entity.type === 'secret_wall') {
                const dx = entity.pos.x - attackCenter.x;
                const dy = entity.pos.y - attackCenter.y;
                const dist = Math.sqrt(dx*dx + dy*dy);
                if (dist < attackRange) {
                    this.engine.createExplosion(entity.pos, '#78716c', 15); // More debris
                    entity.hp = 0; // Mark for deletion
                    this.engine.state.screenShake += 2; // Extra shake for breaking walls
                    this.engine.log(`Smashed wall at ${entity.pos.x.toFixed(1)},${entity.pos.y.toFixed(1)}`);
                }
            }

            const dx = entity.pos.x - attackCenter.x;
            const dy = entity.pos.y - attackCenter.y;
            const dist = Math.sqrt(dx*dx + dy*dy);
            
            if (dist < attackRange) {
                if (entity.type === 'upgrade_shrine') {
                    this.engine.interactWithShrine(entity);
                } else if (entity.type === 'merchant') {
                    this.engine.interactWithMerchant(entity);
                } else if (entity.type === 'quest_board') {
                    this.engine.state.message = "Quest: Survive Chapter " + this.engine.state.level.chapter;
                    setTimeout(() => this.engine.state.message = undefined, 2000);
                } else if (entity.type === 'level_select') {
                    this.engine.state.status = 'level_select';
                } else if (entity.hp) {
                    this.engine.damageEntity(entity, 2 * player.size * (player.strength || 1)); // Damage scales with size and strength
                    this.engine.state.screenShake += 3; // Shake on hit
                }
            }
        });
        
        // Remove destroyed walls immediately
        this.engine.state.entities = this.engine.state.entities.filter(e => (e.type !== 'wall' && e.type !== 'secret_wall') || (e.hp === undefined || e.hp > 0));
    }
}
