import { GameState, Player, LevelInfo } from './types';

const SAVE_PREFIX = 'troll_bridge_save_';

export interface SaveData {
  player: Player;
  level: LevelInfo;
  timestamp: number;
}

export class SaveManager {
  static saveGame(slot: number, state: GameState): boolean {
    const data: SaveData = {
      player: state.player,
      level: state.level,
      timestamp: Date.now(),
    };

    try {
      localStorage.setItem(`${SAVE_PREFIX}${slot}`, JSON.stringify(data));
      return true;
    } catch (error) {
      console.error('Failed to save game:', error);
      return false;
    }
  }

  static loadGame(slot: number): SaveData | null {
    try {
      const json = localStorage.getItem(`${SAVE_PREFIX}${slot}`);
      if (!json) return null;

      return JSON.parse(json) as SaveData;
    } catch (error) {
      console.error('Failed to load save:', error);
      return null;
    }
  }

  static deleteSave(slot: number): void {
    try {
      localStorage.removeItem(`${SAVE_PREFIX}${slot}`);
    } catch (error) {
      console.error('Failed to delete save:', error);
    }
  }

  static getSlotInfo(slot: number) {
    const data = this.loadGame(slot);
    if (!data) return null;

    return {
      timestamp: data.timestamp,
      chapter: data.level.chapter,
      stage: data.level.stage,
      goats: data.player.goats,
      era: data.level.era,
    };
  }
}
