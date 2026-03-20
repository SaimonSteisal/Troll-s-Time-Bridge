import React, { useEffect, useState } from 'react';
import { motion } from 'motion/react';
import { SaveManager } from '../game/saveManager';

interface MainMenuProps {
  onStart: (slot: number) => void;
}

export const MainMenu: React.FC<MainMenuProps> = ({ onStart }) => {
  const [view, setView] = useState<'main' | 'slots' | 'settings'>('main');
  const [slots, setSlots] = useState<any[]>([]);

  useEffect(() => {
    // Load slots info
    const loadedSlots = [1, 2, 3].map(i => ({ id: i, info: SaveManager.getSlotInfo(i) }));
    setSlots(loadedSlots);
  }, [view]);

  // ... (gamepad logic)

  const renderSlots = () => (
    <div className="flex flex-col gap-4 w-full max-w-md z-20">
      <h2 className="text-3xl font-bold text-emerald-400 mb-4 text-center">SELECT SLOT</h2>
      {slots.map(slot => (
        <div key={slot.id} className="flex items-center gap-2">
            <button 
            onClick={() => onStart(slot.id)}
            className="flex-1 bg-black/60 hover:bg-emerald-900/50 border border-white/10 p-4 rounded-lg text-left transition-colors group"
            >
            <div className="text-xl font-bold text-emerald-500 group-hover:text-emerald-300">
                SLOT {slot.id}
            </div>
            {slot.info ? (
                <div className="text-sm text-stone-400">
                CH {slot.info.chapter} • LVL {slot.info.stage} • {slot.info.goats} 🐐 • {new Date(slot.info.timestamp).toLocaleDateString()}
                </div>
            ) : (
                <div className="text-sm text-stone-600">Empty Slot</div>
            )}
            </button>
            {slot.info && (
                <button 
                    onClick={(e) => { e.stopPropagation(); SaveManager.deleteSave(slot.id); setSlots([...slots]); }}
                    className="p-4 bg-red-900/20 hover:bg-red-900/50 border border-red-500/20 rounded-lg text-red-500"
                >
                    🗑️
                </button>
            )}
        </div>
      ))}
      <button onClick={() => setView('main')} className="mt-4 text-stone-500 hover:text-white">BACK</button>
    </div>
  );

  const renderMain = () => (
      <>
        <h1 className="text-5xl md:text-8xl font-bold text-emerald-500 mb-4 font-serif tracking-tighter drop-shadow-lg select-none">
          TROLL'S TIME BRIDGE
        </h1>
        <p className="text-lg md:text-xl text-stone-400 mb-8 max-w-2xl mx-auto select-none">
          Steal goats. Eat cheese. Smash peasants. <br/>
          Travel through time to find the ultimate cheese.
        </p>
        
        <div className="flex flex-col gap-4 w-full max-w-xs mx-auto z-20">
            <button 
            onClick={() => setView('slots')}
            className="px-8 py-4 bg-emerald-600 hover:bg-emerald-500 text-white text-xl font-bold rounded-xl shadow-[0_0_20px_rgba(16,185,129,0.4)] transition-all active:scale-95"
            >
            PLAY
            </button>
            <button 
            onClick={() => setView('settings')}
            className="px-8 py-4 bg-stone-800 hover:bg-stone-700 text-white text-xl font-bold rounded-xl border border-white/10 transition-all active:scale-95"
            >
            SETTINGS
            </button>
        </div>
      </>
  );

  return (
    <div className="flex flex-col items-center justify-center h-screen bg-stone-950 text-white font-mono relative overflow-hidden">
      <div className="pointer-events-none absolute inset-0 bg-[radial-gradient(circle_at_top,_rgba(16,185,129,0.18),_transparent_45%),linear-gradient(180deg,_rgba(255,255,255,0.04),_transparent_35%)]" />
      <div className="pointer-events-none absolute inset-x-0 bottom-0 h-40 bg-gradient-to-t from-emerald-950/30 to-transparent" />
      
      <motion.div 
        initial={{ y: -50, opacity: 0 }}
        animate={{ y: 0, opacity: 1 }}
        className="z-10 text-center px-4 w-full max-w-4xl flex flex-col items-center"
      >
        {view === 'main' && renderMain()}
        {view === 'slots' && renderSlots()}
        {view === 'settings' && (
            <div className="bg-black/80 p-8 rounded-xl border border-white/10 backdrop-blur-md">
                <h2 className="text-3xl font-bold mb-4">SETTINGS</h2>
                <p className="text-stone-400 mb-4">Volume: 100% (Mock)</p>
                <p className="text-stone-400 mb-8">Controls: WASD/Arrows</p>
                <button onClick={() => setView('main')} className="px-6 py-2 bg-stone-700 rounded hover:bg-stone-600">BACK</button>
            </div>
        )}
      </motion.div>
    </div>
  );
};
