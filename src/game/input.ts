import { Vector2 } from './types';

export class InputHandler {
  private keys: Set<string> = new Set();
  private virtualJoystick: Vector2 = { x: 0, y: 0 };
  private virtualAim: Vector2 = { x: 0, y: 0 };
  private virtualAttack: boolean = false;
  private mousePos: Vector2 = { x: 0, y: 0 };
  private isMouseDown: boolean = false;
  public pausePressed: boolean = false; // To prevent toggle spam
  private gamepadIndex: number | null = null;

  constructor() {
    window.addEventListener('keydown', this.handleKeyDown);
    window.addEventListener('keyup', this.handleKeyUp);
    window.addEventListener('mousemove', this.handleMouseMove);
    window.addEventListener('mousedown', this.handleMouseDown);
    window.addEventListener('mouseup', this.handleMouseUp);
    window.addEventListener('gamepadconnected', this.handleGamepadConnected);
    window.addEventListener('gamepaddisconnected', this.handleGamepadDisconnected);
  }

  public cleanup() {
    window.removeEventListener('keydown', this.handleKeyDown);
    window.removeEventListener('keyup', this.handleKeyUp);
    window.removeEventListener('mousemove', this.handleMouseMove);
    window.removeEventListener('mousedown', this.handleMouseDown);
    window.removeEventListener('mouseup', this.handleMouseUp);
    window.removeEventListener('gamepadconnected', this.handleGamepadConnected);
    window.removeEventListener('gamepaddisconnected', this.handleGamepadDisconnected);
  }

  public setVirtualJoystick(x: number, y: number) {
    this.virtualJoystick = { x, y };
  }

  public setVirtualAim(x: number, y: number) {
    this.virtualAim = { x, y };
  }

  public setVirtualAttack(pressed: boolean) {
    this.virtualAttack = pressed;
  }

  public getInput(): { move: Vector2; aim: Vector2 | null; attack: boolean; pause: boolean } {
    const move = { x: 0, y: 0 };
    let aim: Vector2 | null = null;
    let attack = false;
    let pause = false;

    // 1. Keyboard Input
    if (this.keys.has('KeyW')) move.y -= 1;
    if (this.keys.has('KeyS')) move.y += 1;
    if (this.keys.has('KeyA')) move.x -= 1;
    if (this.keys.has('KeyD')) move.x += 1;
    
    let keyAim = { x: 0, y: 0 };
    if (this.keys.has('ArrowUp')) keyAim.y -= 1;
    if (this.keys.has('ArrowDown')) keyAim.y += 1;
    if (this.keys.has('ArrowLeft')) keyAim.x -= 1;
    if (this.keys.has('ArrowRight')) keyAim.x += 1;
    
    if (keyAim.x !== 0 || keyAim.y !== 0) {
        const len = Math.sqrt(keyAim.x * keyAim.x + keyAim.y * keyAim.y);
        aim = { x: keyAim.x / len, y: keyAim.y / len };
        attack = true;
    }

    if (this.keys.has('Space')) attack = true;
    if (this.keys.has('Escape')) pause = true;

    // 2. Virtual Input (Touch)
    move.x += this.virtualJoystick.x;
    move.y += this.virtualJoystick.y;
    if (this.virtualAttack) attack = true;
    if (this.virtualAim.x !== 0 || this.virtualAim.y !== 0) {
        aim = { x: this.virtualAim.x, y: this.virtualAim.y };
        attack = true; // Twin stick style
    }

    // 3. Mouse Input
    if (this.isMouseDown) {
        attack = true;
        const len = Math.sqrt(this.mousePos.x * this.mousePos.x + this.mousePos.y * this.mousePos.y);
        if (len > 0) {
            aim = { x: this.mousePos.x / len, y: this.mousePos.y / len };
        }
    }

    // 4. Gamepad Input
    const gamepad = this.getGamepad();
    if (gamepad) {
      const deadzone = 0.1;
      let gx = gamepad.axes[0];
      let gy = gamepad.axes[1];

      if (Math.abs(gx) < deadzone) gx = 0;
      if (Math.abs(gy) < deadzone) gy = 0;

      move.x += gx;
      move.y += gy;

      // Right stick for aiming
      let rx = gamepad.axes[2];
      let ry = gamepad.axes[3];
      if (Math.abs(rx) > deadzone || Math.abs(ry) > deadzone) {
          const len = Math.sqrt(rx*rx + ry*ry);
          aim = { x: rx/len, y: ry/len };
          attack = true;
      }

      if (gamepad.buttons.some((b, i) => b.pressed && (i < 4))) { // Face buttons
        attack = true;
      }
      
      if (gamepad.buttons[9].pressed) { // Start button usually
          pause = true;
      }
    }

    // Normalize move
    const len = Math.sqrt(move.x * move.x + move.y * move.y);
    if (len > 1) {
      move.x /= len;
      move.y /= len;
    }

    return { move, aim, attack, pause };
  }

  private handleMouseMove = (e: MouseEvent) => {
    const centerX = window.innerWidth / 2;
    const centerY = window.innerHeight / 2;
    this.mousePos = {
      x: e.clientX - centerX,
      y: e.clientY - centerY
    };
  };

  private handleMouseDown = (e: MouseEvent) => {
    this.isMouseDown = true;
  };

  private handleMouseUp = (e: MouseEvent) => {
    this.isMouseDown = false;
  };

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
