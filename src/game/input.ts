import { Vector2 } from './types';

export class InputHandler {
  private keys: Set<string> = new Set();
  private virtualJoystick: Vector2 = { x: 0, y: 0 };
  private virtualAttack: boolean = false;
  public pausePressed: boolean = false; // To prevent toggle spam
  private gamepadIndex: number | null = null;

  constructor() {
    window.addEventListener('keydown', this.handleKeyDown);
    window.addEventListener('keyup', this.handleKeyUp);
    window.addEventListener('gamepadconnected', this.handleGamepadConnected);
    window.addEventListener('gamepaddisconnected', this.handleGamepadDisconnected);
  }

  public cleanup() {
    window.removeEventListener('keydown', this.handleKeyDown);
    window.removeEventListener('keyup', this.handleKeyUp);
    window.removeEventListener('gamepadconnected', this.handleGamepadConnected);
    window.removeEventListener('gamepaddisconnected', this.handleGamepadDisconnected);
  }

  public setVirtualJoystick(x: number, y: number) {
    this.virtualJoystick = { x, y };
  }

  public setVirtualAttack(pressed: boolean) {
    this.virtualAttack = pressed;
  }

  public getInput(): { move: Vector2; attack: boolean; pause: boolean } {
    const move = { x: 0, y: 0 };
    let attack = false;
    let pause = false;

    // 1. Keyboard Input
    if (this.keys.has('KeyW') || this.keys.has('ArrowUp')) move.y -= 1;
    if (this.keys.has('KeyS') || this.keys.has('ArrowDown')) move.y += 1;
    if (this.keys.has('KeyA') || this.keys.has('ArrowLeft')) move.x -= 1;
    if (this.keys.has('KeyD') || this.keys.has('ArrowRight')) move.x += 1;
    if (this.keys.has('Space')) attack = true;
    if (this.keys.has('Escape')) pause = true;

    // 2. Virtual Input (Touch)
    move.x += this.virtualJoystick.x;
    move.y += this.virtualJoystick.y;
    if (this.virtualAttack) attack = true;

    // 3. Gamepad Input
    const gamepad = this.getGamepad();
    if (gamepad) {
      const deadzone = 0.1;
      let gx = gamepad.axes[0];
      let gy = gamepad.axes[1];

      if (Math.abs(gx) < deadzone) gx = 0;
      if (Math.abs(gy) < deadzone) gy = 0;

      move.x += gx;
      move.y += gy;

      if (gamepad.buttons.some((b, i) => b.pressed && (i < 4))) { // Face buttons
        attack = true;
      }
      
      if (gamepad.buttons[9].pressed) { // Start button usually
          pause = true;
      }
    }

    // Normalize
    const len = Math.sqrt(move.x * move.x + move.y * move.y);
    if (len > 1) {
      move.x /= len;
      move.y /= len;
    }

    return { move, attack, pause };
  }

  private handleKeyDown = (e: KeyboardEvent) => {
    this.keys.add(e.code);
  };

  private handleKeyUp = (e: KeyboardEvent) => {
    this.keys.delete(e.code);
  };

  private handleGamepadConnected = (e: GamepadEvent) => {
    console.log("Gamepad connected:", e.gamepad.id);
    this.gamepadIndex = e.gamepad.index;
  };

  private handleGamepadDisconnected = (e: GamepadEvent) => {
    console.log("Gamepad disconnected:", e.gamepad.id);
    if (this.gamepadIndex === e.gamepad.index) {
      this.gamepadIndex = null;
    }
  };

  private getGamepad(): Gamepad | null {
    if (this.gamepadIndex === null) {
      // Try to find one if we haven't yet (sometimes events don't fire on reload)
      const gps = navigator.getGamepads();
      for (let i = 0; i < gps.length; i++) {
        if (gps[i]) {
          this.gamepadIndex = i;
          return gps[i];
        }
      }
      return null;
    }
    return navigator.getGamepads()[this.gamepadIndex];
  }
}
