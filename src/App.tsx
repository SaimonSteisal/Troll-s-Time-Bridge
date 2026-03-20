/**
 * @license
 * SPDX-License-Identifier: Apache-2.0
 */

import React, { useEffect, useState } from 'react';
import Game from './components/Game';

function FatalErrorScreen({ error }: { error: Error }) {
  return (
    <div className="h-screen w-full overflow-auto bg-red-900 p-8 font-mono text-white">
      <h1 className="mb-4 text-2xl font-bold">CRITICAL ERROR</h1>
      <pre className="whitespace-pre-wrap rounded bg-black/50 p-4 text-sm">{error.toString()}</pre>
      <button
        onClick={() => window.location.reload()}
        className="mt-8 rounded bg-white px-4 py-2 font-bold text-red-900"
      >
        RELOAD APP
      </button>
    </div>
  );
}

export default function App() {
  const [fatalError, setFatalError] = useState<Error | null>(null);

  useEffect(() => {
    const handleError = (event: ErrorEvent) => {
      setFatalError(event.error instanceof Error ? event.error : new Error(event.message || 'Unknown runtime error'));
    };

    const handleRejection = (event: PromiseRejectionEvent) => {
      const reason = event.reason;
      setFatalError(reason instanceof Error ? reason : new Error(String(reason)));
    };

    window.addEventListener('error', handleError);
    window.addEventListener('unhandledrejection', handleRejection);

    return () => {
      window.removeEventListener('error', handleError);
      window.removeEventListener('unhandledrejection', handleRejection);
    };
  }, []);

  if (fatalError) {
    return <FatalErrorScreen error={fatalError} />;
  }

  return <Game />;
}
