import React, { useEffect, useRef, useState } from 'react';
import { motion, AnimatePresence } from 'motion/react';
import { GameEngine } from '../game/engine';
import { GameState } from '../game/types';
import { VirtualJoystick } from './VirtualJoystick';
import { MainMenu } from './MainMenu';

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

  const addLog = (msg: string) => {
      console.log(`[Game] ${msg}`);
      setLoadingLog(prev => [...prev.slice(-4), msg]);
  };

  useEffect(() => {
    if (!gameStarted || !canvasRef.current) return;

    const initGame = async () => {
        if (engineRef.current || isInitializingRef.current) return; 

        isInitializingRef.current = true;
        setIsLoading(true);
        setLoadingProgress(10);
        addLog("Initializing Game Engine...");

        try {
            // Simulate loading steps (in a real app, this would be asset loading)
            await new Promise(r => setTimeout(r, 100));
            setLoadingProgress(30);
            addLog("Loading Assets...");

            if (!canvasRef.current) throw new Error("Canvas lost during initialization");

            const engine = new GameEngine(canvasRef.current, (state) => {
              setGameState(prevState => ({ ...state }));
            });
            engineRef.current = engine;

            // Pipe engine logs to UI
            const originalLog = engine.log.bind(engine);
            engine.log = (msg: string) => {
                originalLog(msg);
                addLog(`[Engine] ${msg}`);
            };
            
            await new Promise(r => setTimeout(r, 100));
            setLoadingProgress(60);
            addLog(`Loading Save Slot ${currentSlot}...`);

            // Load game if slot has data, otherwise start new
            engine.loadGame(currentSlot);
            
            setLoadingProgress(90);
            addLog("Starting Game Loop...");
            engine.start(currentSlot);

            setLoadingProgress(100);
            setIsLoading(false);
        } catch (e: any) {
            console.error("Failed to start game engine:", e);
            addLog(`ERROR: ${e.message}`);
            // alert("Failed to start game. Check logs."); // Removed alert to prevent blocking
            
            // Keep loading screen visible for 5 seconds to show error
            setTimeout(() => {
                setIsLoading(false);
                setGameStarted(false);
                engineRef.current = null;
            }, 5000);
        } finally {
            isInitializingRef.current = false;
        }
    };

    initGame();

    return () => {
      // Cleanup on unmount
      if (engineRef.current) {
          engineRef.current.cleanup();
          engineRef.current = null;
      }
      isInitializingRef.current = false;
    };
  }, [gameStarted, currentSlot]);

  const handleStart = (slot: number) => {
    setCurrentSlot(slot);
    setGameStarted(true);
  };

  const handleQuit = () => {
      setGameStarted(false);
      setGameState(null);
  };

  if (!gameStarted) {
    return <MainMenu onStart={handleStart} />;
  }

  return (
    <div className="relative w-full h-screen bg-stone-950 overflow-hidden font-mono select-none touch-none">
      
      {/* Loading Screen Overlay */}
      {(isLoading || !gameState) && (
        <div className="absolute inset-0 z-50 bg-stone-950 flex flex-col items-center justify-center text-white font-mono p-8">
            <h2 className="text-2xl mb-4 animate-pulse">Loading...</h2>
            
            {/* Progress Bar */}
            <div className="w-full max-w-md h-4 bg-stone-800 rounded-full overflow-hidden border border-stone-700 mb-4">
                <motion.div 
                    className="h-full bg-emerald-500"
                    initial={{ width: 0 }}
                    animate={{ width: `${loadingProgress}%` }}
                />
            </div>

            {/* Logs */}
            <div className="w-full max-w-md bg-black/50 p-4 rounded text-xs text-stone-400 font-mono h-32 overflow-y-auto border border-stone-800">
                {loadingLog.map((log, i) => (
                    <div key={i} className="mb-1">{log}</div>
                ))}
            </div>
        </div>
      )}

      {/* HUD */}
      {gameState && gameState.player && (
        <div className="absolute top-0 left-0 w-full p-4 flex justify-between items-start pointer-events-none z-10">
          <div className="flex flex-col gap-2">
            <div className="flex items-center gap-2">
              <div className="w-16 h-16 bg-emerald-900/80 rounded-lg border-2 border-emerald-500/50 flex items-center justify-center text-4xl shadow-lg backdrop-blur-md">
                {gameState.player.hp > 0 ? '👹' : '💀'}
              </div>
              <div className="flex flex-col gap-1">
                {/* HP Bar */}
                <div className="flex items-center gap-2 bg-black/60 p-1.5 rounded-md backdrop-blur-sm border border-white/5">
                  <span className="text-red-500 font-bold text-xs w-6">HP</span>
                  <div className="w-48 h-4 bg-red-950 rounded-sm overflow-hidden relative">
                    <motion.div 
                      className="h-full bg-gradient-to-r from-red-600 to-red-500" 
                      initial={{ width: 0 }}
                      animate={{ width: `${Math.max(0, Math.min(100, (gameState.player.hp / (gameState.player.maxHp || 1)) * 100))}%` }}
                      transition={{ type: 'spring', stiffness: 300, damping: 30 }}
                    />
                  </div>
                  <span className="text-xs text-white/80 w-12 text-right">{Math.ceil(gameState.player.hp)}/{gameState.player.maxHp}</span>
                </div>
                
                {/* Size Bar */}
                <div className="flex items-center gap-2 bg-black/60 p-1.5 rounded-md backdrop-blur-sm border border-white/5">
                  <span className="text-yellow-400 font-bold text-xs w-6">SIZE</span>
                  <div className="w-48 h-2 bg-yellow-950 rounded-sm overflow-hidden relative">
                    <motion.div 
                      className="h-full bg-gradient-to-r from-yellow-500 to-yellow-300" 
                      animate={{ width: `${Math.max(0, Math.min(100, (gameState.player.size / 3) * 100))}%` }}
                    />
                    {/* Min Size Marker */}
                    <div className="absolute top-0 bottom-0 w-0.5 bg-white/20" style={{ left: `${(0.5 / 3) * 100}%` }} />
                  </div>
                </div>
              </div>
            </div>
          </div>

          <div className="flex flex-col items-end gap-2">
            <div className="bg-black/60 p-3 rounded-lg border border-white/10 backdrop-blur-sm text-right shadow-lg">
              <div className="text-stone-400 text-[10px] uppercase tracking-widest mb-1">Current Era</div>
              <div className="text-emerald-400 font-bold text-xl leading-none mb-1">{gameState.level?.era || 'Unknown'}</div>
              <div className="text-stone-500 text-xs flex justify-end gap-2">
                <span>CH {gameState.level?.chapter || 1}</span>
                <span>•</span>
                <span>LVL {gameState.level?.stage || 1}</span>
              </div>
            </div>
            <motion.div 
              key={gameState.player.goats}
              initial={{ scale: 1.2 }}
              animate={{ scale: 1 }}
              className="flex items-center gap-3 bg-black/60 p-2 px-4 rounded-full border border-yellow-500/20 backdrop-blur-sm"
            >
              <span className="text-2xl filter drop-shadow-md">🐐</span>
              <span className="text-white font-bold text-2xl">{gameState.player.goats}</span>
            </motion.div>
          </div>
        </div>
      )}

      {/* Touch Controls */}
      <div className="absolute top-4 right-4 z-50">
        <button
          className="w-12 h-12 bg-stone-800/80 rounded-full border border-white/20 flex items-center justify-center backdrop-blur-sm active:scale-95 transition-transform touch-none select-none"
          onPointerDown={(e) => {
            e.preventDefault();
            e.stopPropagation();
            engineRef.current?.togglePause();
          }}
        >
          <span className="text-xl pointer-events-none">⏸️</span>
        </button>
      </div>

      <div className="absolute bottom-8 left-8 z-20 md:hidden">
        <VirtualJoystick onMove={(x, y) => engineRef.current?.input.setVirtualJoystick(x, y)} />
      </div>
      
      <div className="absolute bottom-8 right-8 z-20 md:hidden">
        <VirtualJoystick 
          color="bg-red-500/80" 
          onMove={(x, y) => engineRef.current?.input.setVirtualAim(x, y)} 
        />
      </div>

      {/* Pause Menu Overlay */}
      <AnimatePresence>
        {gameState?.status === 'paused' && (
          <motion.div 
            initial={{ opacity: 0, backdropFilter: "blur(0px)" }} 
            animate={{ opacity: 1, backdropFilter: "blur(5px)" }} 
            className="absolute inset-0 bg-black/60 flex flex-col items-center justify-center z-50"
          >
            <div className="bg-stone-900/90 p-8 rounded-xl border border-white/10 shadow-2xl w-full max-w-md text-center">
                <h2 className="text-4xl font-bold text-emerald-500 mb-8 font-serif">PAUSED</h2>
                
                <div className="flex flex-col gap-4">
                    <button 
                        onPointerDown={(e) => { e.preventDefault(); engineRef.current?.togglePause(); }}
                        className="px-6 py-3 bg-emerald-700 hover:bg-emerald-600 text-white rounded font-bold touch-none select-none"
                    >
                        RESUME
                    </button>
                    <button 
                        onPointerDown={(e) => { e.preventDefault(); engineRef.current?.saveGame(currentSlot); }}
                        className="px-6 py-3 bg-stone-700 hover:bg-stone-600 text-white rounded font-bold touch-none select-none"
                    >
                        SAVE GAME (Slot {currentSlot})
                    </button>
                    <button 
                        onPointerDown={(e) => { e.preventDefault(); handleQuit(); }}
                        className="px-6 py-3 bg-red-900/50 hover:bg-red-800/50 text-red-200 rounded font-bold border border-red-500/20 touch-none select-none"
                    >
                        QUIT TO MENU
                    </button>
                </div>
            </div>
          </motion.div>
        )}
      </AnimatePresence>

      {/* Level Select Overlay */}
      <AnimatePresence>
        {gameState?.status === 'level_select' && (
          <motion.div 
            initial={{ opacity: 0, backdropFilter: "blur(0px)" }} 
            animate={{ opacity: 1, backdropFilter: "blur(5px)" }} 
            className="absolute inset-0 bg-black/80 flex flex-col items-center justify-center z-50"
          >
            <div className="bg-stone-900/90 p-8 rounded-xl border border-white/10 shadow-2xl w-full max-w-2xl text-center">
                <h2 className="text-4xl font-bold text-blue-500 mb-8 font-serif">TIME BRIDGE</h2>
                
                <div className="grid grid-cols-1 md:grid-cols-3 gap-4 mb-8">
                    {[1, 2, 3].map(chapter => (
                        <div key={chapter} className="flex flex-col gap-2">
                            <h3 className="text-xl font-bold text-stone-300">Chapter {chapter}</h3>
                            <div className="flex flex-col gap-2">
                                {[1, 2, 3].map(stage => {
                                    // Simple unlock logic: can only jump to chapters/stages you've reached or earlier
                                    const isUnlocked = chapter < (gameState.level.chapter || 1) || 
                                                       (chapter === (gameState.level.chapter || 1) && stage <= (gameState.level.stage || 1));
                                    return (
                                        <button 
                                            key={stage}
                                            disabled={!isUnlocked}
                                            onPointerDown={(e) => { 
                                                e.preventDefault(); 
                                                engineRef.current?.jumpToLevel(chapter, stage); 
                                            }}
                                            className={`px-4 py-2 rounded font-bold touch-none select-none transition-colors ${
                                                isUnlocked 
                                                ? 'bg-blue-900/50 hover:bg-blue-800/50 text-blue-200 border border-blue-500/30' 
                                                : 'bg-stone-800/50 text-stone-600 border border-stone-700/30 cursor-not-allowed'
                                            }`}
                                        >
                                            Stage {stage}
                                        </button>
                                    );
                                })}
                            </div>
                        </div>
                    ))}
                </div>

                <button 
                    onPointerDown={(e) => { 
                        e.preventDefault(); 
                        if (engineRef.current) {
                            engineRef.current.state.status = 'playing';
                        }
                    }}
                    className="px-8 py-3 bg-stone-700 hover:bg-stone-600 text-white rounded font-bold touch-none select-none"
                >
                    CANCEL
                </button>
            </div>
          </motion.div>
        )}
      </AnimatePresence>

      {/* Game Over / Level Complete Overlay */}
      <AnimatePresence>
        {gameState?.status === 'game_over' && (
          <motion.div 
            initial={{ opacity: 0, backdropFilter: "blur(0px)" }} 
            animate={{ opacity: 1, backdropFilter: "blur(10px)" }} 
            className="absolute inset-0 bg-black/80 flex flex-col items-center justify-center z-50"
          >
            <motion.h1 
              initial={{ scale: 0.5, opacity: 0 }}
              animate={{ scale: 1, opacity: 1 }}
              className="text-7xl font-bold text-red-600 mb-4 font-serif tracking-tighter"
            >
              YOU DIED
            </motion.h1>
            <p className="text-stone-400 mb-8 text-xl">The trolls of the future will not remember you.</p>
            <button 
              onPointerDown={(e) => { e.preventDefault(); e.stopPropagation(); engineRef.current?.restart(); }}
              className="px-8 py-3 bg-emerald-700 hover:bg-emerald-600 text-white rounded font-bold transition-colors border-2 border-emerald-500 shadow-[0_0_20px_rgba(16,185,129,0.3)] cursor-pointer touch-none select-none"
            >
              TRY AGAIN
            </button>
          </motion.div>
        )}
      </AnimatePresence>

      {/* Canvas Layer */}
      <canvas 
        ref={canvasRef}
        className="block w-full h-full image-pixelated cursor-crosshair"
      />
      
      {/* Controls Hint */}
      <div className="absolute bottom-4 left-1/2 -translate-x-1/2 text-white/20 text-xs pointer-events-none font-mono hidden md:block">
        WASD to Move • Mouse/Arrows to Aim/Attack • Gamepad Supported
      </div>

      {/* Debug Overlay */}
      <div className="absolute top-20 left-4 z-0 pointer-events-none opacity-50 font-mono text-[10px] text-green-400 bg-black/80 p-2 rounded max-w-xs">
          <div>FPS: {Math.round(1000 / (engineRef.current?.lastTime ? (performance.now() - engineRef.current.lastTime) + 0.1 : 16))}</div>
          <div>POS: {gameState?.player.pos.x.toFixed(1)}, {gameState?.player.pos.y.toFixed(1)}</div>
          <div>LOGS:</div>
          {engineRef.current?.debugLog.slice(0, 5).map((log, i) => (
              <div key={i}>{log}</div>
          ))}
      </div>
    </div>
  );
}
