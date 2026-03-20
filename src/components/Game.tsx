import React, { useCallback, useEffect, useRef, useState } from 'react';
import { motion, AnimatePresence } from 'motion/react';
import { GameEngine } from '../game/engine';
import { GameState } from '../game/types';
import { VirtualJoystick } from './VirtualJoystick';
import { MainMenu } from './MainMenu';

const UI_SYNC_MS = 80;

function snapshotGameState(state: GameState): GameState {
  return {
    ...state,
    player: { ...state.player },
    level: { ...state.level },
    entities: state.entities,
    projectiles: state.projectiles,
    particles: state.particles,
    camera: { ...state.camera },
  };
}

export default function Game() {
  const canvasRef = useRef<HTMLCanvasElement>(null);
  const [gameState, setGameState] = useState<GameState | null>(null);
  const engineRef = useRef<GameEngine | null>(null);
  const isInitializingRef = useRef(false);
  const [gameStarted, setGameStarted] = useState(false);
  const [currentSlot, setCurrentSlot] = useState<number>(1);
  const [isLoading, setIsLoading] = useState(false);
  const [loadingProgress, setLoadingProgress] = useState(0);
  const [loadingLog, setLoadingLog] = useState<string[]>([]);
  const lastUiSyncRef = useRef(0);
  const loadingResetTimerRef = useRef<number | null>(null);

  const clearLoadingResetTimer = useCallback(() => {
    if (loadingResetTimerRef.current !== null) {
      window.clearTimeout(loadingResetTimerRef.current);
      loadingResetTimerRef.current = null;
    }
  }, []);

  const addLog = useCallback((msg: string) => {
    console.log(`[Game] ${msg}`);
    setLoadingLog((prev) => [...prev.slice(-4), msg]);
  }, []);

  const syncUiState = useCallback((state: GameState, force = false) => {
    const now = performance.now();
    if (!force && now - lastUiSyncRef.current < UI_SYNC_MS) return;
    lastUiSyncRef.current = now;
    setGameState(snapshotGameState(state));
  }, []);

  useEffect(() => {
    if (!gameStarted || !canvasRef.current) return;

    const initGame = async () => {
      if (engineRef.current || isInitializingRef.current) return;

      isInitializingRef.current = true;
      setIsLoading(true);
      setLoadingProgress(10);
      addLog('Initializing Game Engine...');

      try {
        await new Promise((resolve) => setTimeout(resolve, 100));
        setLoadingProgress(30);
        addLog('Loading Assets...');

        if (!canvasRef.current) throw new Error('Canvas lost during initialization');

        const engine = new GameEngine(canvasRef.current, (state) => {
          syncUiState(state);
        });
        engineRef.current = engine;

        const originalLog = engine.log.bind(engine);
        engine.log = (msg: string) => {
          originalLog(msg);
          addLog(`[Engine] ${msg}`);
        };

        await new Promise((resolve) => setTimeout(resolve, 100));
        setLoadingProgress(60);
        addLog(`Loading Save Slot ${currentSlot}...`);

        engine.loadGame(currentSlot);

        setLoadingProgress(90);
        addLog('Starting Game Loop...');
        engine.start(currentSlot);
        syncUiState(engine.state, true);

        setLoadingProgress(100);
        setIsLoading(false);
      } catch (error) {
        console.error('Failed to start game engine:', error);
        const message = error instanceof Error ? error.message : 'Unknown startup error';
        addLog(`ERROR: ${message}`);

        clearLoadingResetTimer();
        loadingResetTimerRef.current = window.setTimeout(() => {
          setIsLoading(false);
          setGameStarted(false);
          engineRef.current = null;
          loadingResetTimerRef.current = null;
        }, 5000);
      } finally {
        isInitializingRef.current = false;
      }
    };

    initGame();

    return () => {
      clearLoadingResetTimer();
      if (engineRef.current) {
        engineRef.current.cleanup();
        engineRef.current = null;
      }
      isInitializingRef.current = false;
    };
  }, [addLog, clearLoadingResetTimer, currentSlot, gameStarted, syncUiState]);

  const handleStart = (slot: number) => {
    setCurrentSlot(slot);
    setGameStarted(true);
  };

  const handleQuit = () => {
    clearLoadingResetTimer();
    setGameStarted(false);
    setGameState(null);
  };

  if (!gameStarted) {
    return <MainMenu onStart={handleStart} />;
  }

  return (
    <div className="relative h-screen w-full overflow-hidden bg-stone-950 font-mono select-none touch-none">
      {(isLoading || !gameState) && (
        <div className="absolute inset-0 z-50 flex flex-col items-center justify-center bg-stone-950 p-8 font-mono text-white">
          <h2 className="mb-4 text-2xl animate-pulse">Loading...</h2>
          <div className="mb-4 h-4 w-full max-w-md overflow-hidden rounded-full border border-stone-700 bg-stone-800">
            <motion.div className="h-full bg-emerald-500" initial={{ width: 0 }} animate={{ width: `${loadingProgress}%` }} />
          </div>
          <div className="h-32 w-full max-w-md overflow-y-auto rounded border border-stone-800 bg-black/50 p-4 font-mono text-xs text-stone-400">
            {loadingLog.map((log, i) => (
              <div key={i} className="mb-1">{log}</div>
            ))}
          </div>
        </div>
      )}

      {gameState && gameState.player && (
        <div className="pointer-events-none absolute left-0 top-0 z-10 flex w-full items-start justify-between p-4">
          <div className="flex flex-col gap-2">
            <div className="flex items-center gap-2">
              <div className="flex h-16 w-16 items-center justify-center rounded-lg border-2 border-emerald-500/50 bg-emerald-900/80 text-4xl shadow-lg backdrop-blur-md">
                {gameState.player.hp > 0 ? '👹' : '💀'}
              </div>
              <div className="flex flex-col gap-1">
                <div className="flex items-center gap-2 rounded-md border border-white/5 bg-black/60 p-1.5 backdrop-blur-sm">
                  <span className="w-6 text-xs font-bold text-red-500">HP</span>
                  <div className="relative h-4 w-48 overflow-hidden rounded-sm bg-red-950">
                    <motion.div
                      className="h-full bg-gradient-to-r from-red-600 to-red-500"
                      initial={{ width: 0 }}
                      animate={{ width: `${Math.max(0, Math.min(100, (gameState.player.hp / (gameState.player.maxHp || 1)) * 100))}%` }}
                      transition={{ type: 'spring', stiffness: 300, damping: 30 }}
                    />
                  </div>
                  <span className="w-12 text-right text-xs text-white/80">{Math.ceil(gameState.player.hp)}/{gameState.player.maxHp}</span>
                </div>

                <div className="flex items-center gap-2 rounded-md border border-white/5 bg-black/60 p-1.5 backdrop-blur-sm">
                  <span className="w-6 text-xs font-bold text-yellow-400">SIZE</span>
                  <div className="relative h-2 w-48 overflow-hidden rounded-sm bg-yellow-950">
                    <motion.div className="h-full bg-gradient-to-r from-yellow-500 to-yellow-300" animate={{ width: `${Math.max(0, Math.min(100, (gameState.player.size / 3) * 100))}%` }} />
                    <div className="absolute bottom-0 top-0 w-0.5 bg-white/20" style={{ left: `${(0.5 / 3) * 100}%` }} />
                  </div>
                </div>
              </div>
            </div>
          </div>

          <div className="flex flex-col items-end gap-2">
            <div className="rounded-lg border border-white/10 bg-black/60 p-3 text-right shadow-lg backdrop-blur-sm">
              <div className="mb-1 text-[10px] uppercase tracking-widest text-stone-400">Current Era</div>
              <div className="mb-1 text-xl font-bold leading-none text-emerald-400">{gameState.level?.era || 'Unknown'}</div>
              <div className="flex justify-end gap-2 text-xs text-stone-500">
                <span>CH {gameState.level?.chapter || 1}</span>
                <span>•</span>
                <span>LVL {gameState.level?.stage || 1}</span>
              </div>
            </div>
            <motion.div key={gameState.player.goats} initial={{ scale: 1.2 }} animate={{ scale: 1 }} className="flex items-center gap-3 rounded-full border border-yellow-500/20 bg-black/60 p-2 px-4 backdrop-blur-sm">
              <span className="text-2xl filter drop-shadow-md">🐐</span>
              <span className="text-2xl font-bold text-white">{gameState.player.goats}</span>
            </motion.div>
          </div>
        </div>
      )}

      <div className="absolute right-4 top-4 z-50">
        <button
          className="flex h-12 w-12 items-center justify-center rounded-full border border-white/20 bg-stone-800/80 backdrop-blur-sm transition-transform active:scale-95 touch-none select-none"
          onPointerDown={(e) => {
            e.preventDefault();
            e.stopPropagation();
            engineRef.current?.togglePause();
            if (engineRef.current) syncUiState(engineRef.current.state, true);
          }}
          aria-label="Pause game"
        >
          <span className="pointer-events-none text-xl">⏸️</span>
        </button>
      </div>

      <div className="absolute bottom-8 left-8 z-20 md:hidden">
        <VirtualJoystick onMove={(x, y) => engineRef.current?.input.setVirtualJoystick(x, y)} />
      </div>

      <div className="absolute bottom-8 right-8 z-20 md:hidden">
        <VirtualJoystick color="bg-red-500/80" onMove={(x, y) => engineRef.current?.input.setVirtualAim(x, y)} />
      </div>

      <AnimatePresence>
        {gameState?.status === 'paused' && (
          <motion.div initial={{ opacity: 0, backdropFilter: 'blur(0px)' }} animate={{ opacity: 1, backdropFilter: 'blur(5px)' }} className="absolute inset-0 z-50 flex flex-col items-center justify-center bg-black/60">
            <div className="w-full max-w-md rounded-xl border border-white/10 bg-stone-900/90 p-8 text-center shadow-2xl">
              <h2 className="mb-8 text-4xl font-bold text-emerald-500 font-serif">PAUSED</h2>
              <div className="flex flex-col gap-4">
                <button
                  onPointerDown={(e) => {
                    e.preventDefault();
                    engineRef.current?.togglePause();
                    if (engineRef.current) syncUiState(engineRef.current.state, true);
                  }}
                  className="rounded bg-emerald-700 px-6 py-3 font-bold text-white touch-none select-none hover:bg-emerald-600"
                >
                  RESUME
                </button>
                <button
                  onPointerDown={(e) => {
                    e.preventDefault();
                    engineRef.current?.saveGame(currentSlot);
                    if (engineRef.current) syncUiState(engineRef.current.state, true);
                  }}
                  className="rounded bg-stone-700 px-6 py-3 font-bold text-white touch-none select-none hover:bg-stone-600"
                >
                  SAVE GAME (Slot {currentSlot})
                </button>
                <button
                  onPointerDown={(e) => {
                    e.preventDefault();
                    handleQuit();
                  }}
                  className="rounded border border-red-500/20 bg-red-900/50 px-6 py-3 font-bold text-red-200 touch-none select-none hover:bg-red-800/50"
                >
                  QUIT TO MENU
                </button>
              </div>
            </div>
          </motion.div>
        )}
      </AnimatePresence>

      <canvas ref={canvasRef} className="h-full w-full" aria-label="Troll's Time Bridge game canvas" />
    </div>
  );
}
