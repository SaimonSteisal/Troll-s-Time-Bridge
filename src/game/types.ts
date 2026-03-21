export type EntityType = 'player' | 'wall' | 'floor' | 'cheese' | 'goat' | 'peasant' | 'metalist' | 'knight' | 'archer' | 'thief' | 'mage' | 'bridge' | 'portal' | 'secret_wall' | 'projectile' | 'boss_head' | 'upgrade_shrine' | 'goat_pen' | 'merchant' | 'quest_board' | 'level_select';

export interface Vector2 {
  x: number;
  y: number;
}

export interface Entity {
  id: string;
  type: EntityType;
  pos: Vector2;
  size: number; // 1.0 is standard tile size
  color: string;
  sprite?: string; // Emoji for now
  velocity?: Vector2;
  hp?: number;
  maxHp?: number;
  damage?: number;
  isSolid: boolean;
  facing?: 'left' | 'right';
  target?: Vector2; // For AI or projectiles
  cost?: number; // For upgrades
  upgradeType?: 'maxHp' | 'maxSize' | 'strength';
  life?: number; // For projectiles or temporary entities
  hitTimer?: number; // For damage flash effect
  
  // Animation State
  animState?: {
      currentAnim: string;
      frameIndex: number;
      timer: number;
      facing: 'left' | 'right';
  };
}

export interface Player extends Entity {
  cheese: number;
  goats: number; // Persistent currency
  maxSize: number;
  minSize: number;
  iframes: number;
  attackCooldown: number;
  strength: number; // Damage multiplier
  aimDir?: Vector2; // Omnidirectional attack aiming
  
  // Animation State
  animState?: {
      currentAnim: string;
      frameIndex: number;
      timer: number;
      facing: 'left' | 'right';
  };
}

export interface LevelInfo {
  chapter: number;
  stage: number;
  era: string;
  theme: LevelTheme;
  isHub: boolean;
}

export type LevelTheme = 'medieval' | 'industrial' | 'cyberpunk' | 'void';

export interface GameState {
  status: 'playing' | 'game_over' | 'level_transition' | 'victory' | 'paused' | 'level_select';
  player: Player;
  entities: Entity[];
  projectiles: Entity[];
  level: LevelInfo;
  camera: Vector2;
  screenShake: number;
  particles: Particle[];
  message?: string;
}

export interface Particle {
  id: string;
  pos: Vector2;
  velocity: Vector2;
  life: number;
  color: string;
  size: number;
}
