import { GameState, Vector2, Entity } from '../types';

export class LevelGenerator {
  
  public generateLevel(state: GameState) {
    try {
        state.entities = [];
        state.projectiles = [];
        
        if (state.level.isHub) {
          this.generateHub(state);
        } else {
          this.generateDungeon(state);
        }
        
        // Reset player pos
        state.player.pos = { x: 2, y: 2 };
    } catch (e) {
        console.error("Level Generation Failed:", e);
        state.message = "Level Gen Failed! Resetting...";
        // Fallback to simple empty room
        state.entities = [];
        state.player.pos = { x: 5, y: 5 };
    }
  }

  private generateHub(state: GameState) {
    state.message = "THE TROLL'S LAIR";
    state.player.pos = { x: 10, y: 10 };
    
    // Hub Floor (Grass/Stone)
    for (let x = 0; x < 20; x++) {
      for (let y = 0; y < 20; y++) {
        // Walls around
        if (x === 0 || x === 19 || y === 0 || y === 19) {
          state.entities.push({
            id: `hub_wall_${x}_${y}`, type: 'wall', pos: { x, y }, size: 1, color: '#44403c', sprite: '🌲', isSolid: true
          });
        }
      }
    }

    // Goat Pen
    for (let x = 14; x < 18; x++) {
      for (let y = 2; y < 6; y++) {
        if (x === 14 || x === 17 || y === 2 || y === 5) {
           if (x !== 15 || y !== 5) { // Gate
             state.entities.push({
               id: `pen_fence_${x}_${y}`, type: 'wall', pos: { x, y }, size: 1, color: '#a8a29e', sprite: '🪵', isSolid: true
             });
           }
        }
      }
    }
    // Display collected goats in pen (visual only)
    const displayGoats = Math.min(state.player.goats, 10);
    for (let i = 0; i < displayGoats; i++) {
        state.entities.push({
            id: `hub_goat_${i}`, type: 'goat', 
            pos: { x: 15 + Math.random() * 1.5, y: 3 + Math.random() * 1.5 }, 
            size: 0.6, color: '#fff', sprite: '🐐', isSolid: false
        });
    }

    // Upgrade Shrines
    state.entities.push({
        id: 'shrine_hp', type: 'upgrade_shrine', pos: { x: 4, y: 4 }, size: 1.5, color: '#ef4444', sprite: '❤️', isSolid: true,
        cost: 5, upgradeType: 'maxHp'
    });
    state.entities.push({
        id: 'shrine_str', type: 'upgrade_shrine', pos: { x: 8, y: 4 }, size: 1.5, color: '#f59e0b', sprite: '💪', isSolid: true,
        cost: 10, upgradeType: 'strength'
    });

    // Merchant
    state.entities.push({
        id: 'merchant', type: 'merchant', pos: { x: 6, y: 8 }, size: 1.2, color: '#6366f1', sprite: '🧙‍♂️', isSolid: true,
        cost: 5
    });

    // Quest Board
    state.entities.push({
        id: 'quest_board', type: 'quest_board', pos: { x: 12, y: 8 }, size: 1.5, color: '#d4d4d8', sprite: '📜', isSolid: true
    });

    // Level Select Shrine
    state.entities.push({
        id: 'level_select', type: 'level_select', pos: { x: 10, y: 4 }, size: 1.5, color: '#3b82f6', sprite: '🗺️', isSolid: true
    });

    // Portal to Adventure
    state.entities.push({
      id: 'portal', type: 'portal', pos: { x: 10, y: 15 }, size: 2, color: '#a855f7', sprite: '🌀', isSolid: false
    });
  }

  private generateDungeon(state: GameState) {
    state.message = `Level ${state.level.stage}`;
    const roomSize = 40; // Increased size
    
    // Walls
    for (let x = -1; x <= roomSize; x++) {
      for (let y = -1; y <= roomSize; y++) {
        if (x === -1 || x === roomSize || y === -1 || y === roomSize) {
          state.entities.push({
            id: `wall_${x}_${y}`, type: 'wall', pos: { x, y }, size: 1, color: '#57534e', sprite: '🪨', isSolid: true
          });
        } else if (Math.random() < 0.08) {
          // Random obstacles
          state.entities.push({
            id: `obs_${x}_${y}`, type: 'wall', pos: { x, y }, size: 1, color: '#57534e', sprite: '🪨', isSolid: true
          });
        }
      }
    }

    // Ensure Path from Start (2,2) to End (roomSize-2, roomSize-2)
    this.ensurePath(state, {x: 2, y: 2}, {x: roomSize-2, y: roomSize-2});

    // Secret Areas (Small gaps)
    // Create a "treasure room" accessible only by small gap
    const secretX = roomSize + 2;
    const secretY = 5;
    // Walls around secret room
    for (let x = roomSize; x < roomSize + 5; x++) {
      for (let y = 2; y < 8; y++) {
        if (x === roomSize && y === 5) {
           // The Gap
           state.entities.push({
            id: `secret_gap`, type: 'secret_wall', pos: { x, y }, size: 1, color: '#44403c', sprite: '🧱', isSolid: true
          });
        } else if (x === roomSize || x === roomSize + 4 || y === 2 || y === 7) {
          state.entities.push({
            id: `secret_wall_${x}_${y}`, type: 'wall', pos: { x, y }, size: 1, color: '#57534e', sprite: '🪨', isSolid: true
          });
        }
      }
    }
    // Cheese in secret room
    state.entities.push({
      id: 'secret_cheese', type: 'cheese', pos: { x: roomSize + 2, y: 5 }, size: 0.5, color: '#fbbf24', sprite: '🧀', isSolid: false
    });


    // Enemies
    const enemyCount = 5 + state.level.stage * 2;
    for (let i = 0; i < enemyCount; i++) {
      const rand = Math.random();
      let type: 'peasant' | 'metalist' | 'knight' | 'archer' | 'thief' | 'mage' = 'peasant';
      let sprite = '👨‍🌾';
      let color = '#d97706';
      let hp = 20;
      let size = 1;

      if (state.level.stage > 1) {
          if (rand > 0.85) {
              type = 'metalist';
              sprite = '🎸';
              color = '#000';
              hp = 40;
          } else if (rand > 0.7) {
              type = 'knight';
              sprite = '🛡️';
              color = '#94a3b8';
              hp = 60;
              size = 1.2;
          } else if (rand > 0.55) {
              type = 'archer';
              sprite = '🏹';
              color = '#22c55e';
              hp = 15;
              size = 0.8;
          } else if (rand > 0.4) {
              type = 'mage';
              sprite = '🧙';
              color = '#8b5cf6';
              hp = 25;
              size = 0.9;
          } else if (rand > 0.25) {
              type = 'thief';
              sprite = '🥷';
              color = '#334155';
              hp = 10;
              size = 0.7;
          }
      }

      state.entities.push({
        id: `enemy_${i}`,
        type: type,
        pos: { x: Math.random() * (roomSize - 4) + 2, y: Math.random() * (roomSize - 4) + 2 },
        size: size,
        color: color,
        sprite: sprite,
        hp: hp,
        maxHp: hp,
        isSolid: true,
        facing: 'left'
      });
    }

    // Boss Heads (Every 3rd level)
    if (state.level.stage % 3 === 0) {
      for (let i = 0; i < 3; i++) {
        state.entities.push({
          id: `boss_${i}`,
          type: 'boss_head',
          pos: { x: roomSize - 5, y: 5 + i * 5 },
          size: 2,
          color: '#ef4444',
          sprite: '👹',
          hp: 100,
          maxHp: 100,
          isSolid: true
        });
      }
      state.message = "BOSS BATTLE: THE THREE HEADS";
    }

    // Goats
    for (let i = 0; i < 8; i++) {
      state.entities.push({
        id: `goat_${i}`,
        type: 'goat',
        pos: { x: Math.random() * (roomSize - 4) + 2, y: Math.random() * (roomSize - 4) + 2 },
        size: 0.8,
        color: '#fff',
        sprite: '🐐',
        hp: 10,
        maxHp: 10,
        isSolid: true,
        facing: Math.random() > 0.5 ? 'left' : 'right'
      });
    }

    // Portal
    state.entities.push({
      id: 'portal',
      type: 'portal',
      pos: { x: roomSize - 2, y: roomSize - 2 },
      size: 1.5,
      color: '#a855f7',
      sprite: '🌀',
      isSolid: false
    });
  }

  private ensurePath(state: GameState, start: Vector2, end: Vector2) {
      let current = { ...start };
      let safety = 0;
      while ((Math.round(current.x) !== Math.round(end.x) || Math.round(current.y) !== Math.round(end.y)) && safety < 1000) {
          safety++;
          // Remove any wall at current
          const wallIndex = state.entities.findIndex(e => e.type === 'wall' && Math.round(e.pos.x) === Math.round(current.x) && Math.round(e.pos.y) === Math.round(current.y));
          if (wallIndex !== -1) {
              state.entities.splice(wallIndex, 1);
          }

          // Move towards end
          if (current.x < end.x) current.x++;
          else if (current.x > end.x) current.x--;
          else if (current.y < end.y) current.y++;
          else if (current.y > end.y) current.y--;
          
          // Also clear neighbors for wider path
           const wallIndex2 = state.entities.findIndex(e => e.type === 'wall' && Math.round(e.pos.x) === Math.round(current.x+1) && Math.round(e.pos.y) === Math.round(current.y));
           if (wallIndex2 !== -1) state.entities.splice(wallIndex2, 1);
      }
      if (safety >= 1000) {
          console.warn("LevelGenerator: ensurePath timed out!");
      }
  }
}
