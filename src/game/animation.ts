export interface AnimationFrame {
  x: number;
  y: number;
  w: number;
  h: number;
  duration: number;
}

export interface Animation {
  name: string;
  frames: AnimationFrame[];
  loop: boolean;
}

export interface SpriteConfig {
  src: string;
  width: number;
  height: number;
  animations: Record<string, Animation>;
}

// Basic Troll Animation Config (Placeholder)
export const TROLL_SPRITE: SpriteConfig = {
  src: 'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/other/showdown/shiny/150.gif', // Placeholder (Mewtwo as Troll?) - actually let's use a static sheet logic, but for now we might need to just use a simple placeholder image or draw logic.
  // Realistically, for a custom game, we'd load a sprite sheet. 
  // Let's assume a 4x4 grid sprite sheet for now.
  width: 128,
  height: 128,
  animations: {
    idle: {
      name: 'idle',
      loop: true,
      frames: [
        { x: 0, y: 0, w: 32, h: 32, duration: 0.2 },
        { x: 32, y: 0, w: 32, h: 32, duration: 0.2 }
      ]
    },
    run: {
      name: 'run',
      loop: true,
      frames: [
        { x: 0, y: 32, w: 32, h: 32, duration: 0.1 },
        { x: 32, y: 32, w: 32, h: 32, duration: 0.1 },
        { x: 64, y: 32, w: 32, h: 32, duration: 0.1 },
        { x: 96, y: 32, w: 32, h: 32, duration: 0.1 }
      ]
    }
  }
};

export class AnimationController {
  private currentAnim: Animation | null = null;
  private frameIndex: number = 0;
  private timer: number = 0;
  
  constructor(config: SpriteConfig) {
      // Initialize
  }

  public play(animName: string) {
      // ...
  }

  public update(dt: number) {
      // ...
  }
  
  public getFrame(): AnimationFrame | null {
      if (!this.currentAnim) return null;
      return this.currentAnim.frames[this.frameIndex];
  }
}
