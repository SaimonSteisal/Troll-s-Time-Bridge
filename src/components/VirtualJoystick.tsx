import React, { useEffect, useRef, useState } from 'react';

interface JoystickProps {
  onMove: (x: number, y: number) => void;
  color?: string;
}

export function VirtualJoystick({ onMove, color = 'bg-emerald-500/80' }: JoystickProps) {
  const containerRef = useRef<HTMLDivElement>(null);
  const stickRef = useRef<HTMLDivElement>(null);
  const activeRef = useRef(false);
  const touchId = useRef<number | null>(null);
  
  // We use a ref for position to avoid re-renders, but we need to update the DOM manually
  const updateStickPosition = (x: number, y: number) => {
      if (stickRef.current) {
          stickRef.current.style.transform = `translate(calc(-50% + ${x}px), calc(-50% + ${y}px))`;
      }
  };

  useEffect(() => {
    const container = containerRef.current;
    if (!container) return;

    const handleStart = (e: TouchEvent) => {
      e.preventDefault();
      // If already active, ignore new touches
      if (activeRef.current) return;

      const touch = e.changedTouches[0];
      touchId.current = touch.identifier;
      activeRef.current = true;
      updatePosition(touch.clientX, touch.clientY);
    };

    const handleMove = (e: TouchEvent) => {
      e.preventDefault();
      if (!activeRef.current) return;
      
      for (let i = 0; i < e.changedTouches.length; i++) {
        if (e.changedTouches[i].identifier === touchId.current) {
          updatePosition(e.changedTouches[i].clientX, e.changedTouches[i].clientY);
          break;
        }
      }
    };

    const handleEnd = (e: TouchEvent) => {
      e.preventDefault();
      for (let i = 0; i < e.changedTouches.length; i++) {
        if (e.changedTouches[i].identifier === touchId.current) {
          activeRef.current = false;
          updateStickPosition(0, 0);
          onMove(0, 0);
          touchId.current = null;
          break;
        }
      }
    };

    const updatePosition = (clientX: number, clientY: number) => {
      if (!container) return;
      const rect = container.getBoundingClientRect();
      const centerX = rect.left + rect.width / 2;
      const centerY = rect.top + rect.height / 2;
      
      const maxDist = rect.width / 2;
      
      let dx = clientX - centerX;
      let dy = clientY - centerY;
      
      const dist = Math.sqrt(dx * dx + dy * dy);
      
      if (dist > maxDist) {
        dx = (dx / dist) * maxDist;
        dy = (dy / dist) * maxDist;
      }
      
      updateStickPosition(dx, dy);
      onMove(dx / maxDist, dy / maxDist);
    };

    container.addEventListener('touchstart', handleStart, { passive: false });
    window.addEventListener('touchmove', handleMove, { passive: false });
    window.addEventListener('touchend', handleEnd);
    window.addEventListener('touchcancel', handleEnd); // Add cancel handler

    return () => {
      container.removeEventListener('touchstart', handleStart);
      window.removeEventListener('touchmove', handleMove);
      window.removeEventListener('touchend', handleEnd);
      window.removeEventListener('touchcancel', handleEnd);
    };
  }, [onMove]);

  return (
    <div 
      ref={containerRef}
      className="relative w-32 h-32 bg-black/30 rounded-full border-2 border-white/20 backdrop-blur-sm touch-none"
    >
      <div 
        ref={stickRef}
        className={`absolute w-12 h-12 ${color} rounded-full shadow-lg`}
        style={{
          left: '50%',
          top: '50%',
          transform: 'translate(-50%, -50%)'
        }}
      />
    </div>
  );
}
