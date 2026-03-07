import { GameState, Player, LevelInfo } from './types';

const SAVE_PREFIX = 'troll_bridge_save_';

export interface SaveData {
  player: Player;
  level: LevelInfo;
  timestamp: number;
}

export interface SaveSlotInfo {
  timestamp: number;
  chapter: number;
  stage: number;
  goats: number;
  era: string;
}

export class SaveManager {
  static saveGame(slot: number, state: GameState) {
    const data: SaveData = {
      player: state.player,
      level: state.level,
      timestamp: Date.now()
    };
    localStorage.setItem(`${SAVE_PREFIX}${slot}`, JSON.stringify(data));
  }

  static loadGame(slot: number): SaveData | null {
    const json = localStorage.getItem(`${SAVE_PREFIX}${slot}`);
    if (!json) return null;
    try {
      return JSON.parse(json);
    } catch (e) {
      console.error('Failed to load save:', e);
      return null;
    }
  }

  static deleteSave(slot: number) {
    localStorage.removeItem(`${SAVE_PREFIX}${slot}`);
  }

  static getSlotInfo(slot: number): SaveSlotInfo | null {
    const data = this.loadGame(slot);
    if (!data) return null;
    return {
      timestamp: data.timestamp,
      chapter: data.level.chapter,
      stage: data.level.stage,
      goats: data.player.goats,
      era: data.level.era
    };
  }
}
