'use client';

import { useHealth } from '@/hooks/usePipeline';
import { Activity, Database, Clock, CheckCircle, AlertTriangle, XCircle } from 'lucide-react';

export default function Header() {
  const { health, isLoading, isError } = useHealth();

  if (isLoading) return <div className="p-4 border-b border-green-500/30 text-green-400">Loading system status...</div>;
  if (isError || !health) return <div className="p-4 border-b border-red-500/30 text-red-500 flex items-center gap-2"><XCircle className="w-5 h-5"/> Error connecting to Health API</div>;

  const isOk = health.status === 'ok';

  return (
    <header className="border-b border-green-500/30 bg-black/50 backdrop-blur-md p-6">
      <div className="max-w-7xl mx-auto flex flex-col md:flex-row items-center justify-between gap-4">
        
        <div className="flex items-center gap-3">
          <div className="relative">
            <Activity className={`w-8 h-8 ${isOk ? 'text-green-400' : 'text-yellow-400'}`} />
            {isOk && (
              <span className="absolute top-0 right-0 w-3 h-3 bg-green-500 rounded-full animate-ping"></span>
            )}
          </div>
          <div>
            <h1 className="text-2xl font-bold text-white tracking-widest uppercase">Pipeline Matrix</h1>
            <p className="text-xs text-green-500/70 uppercase tracking-widest font-mono">Real-time DB Telemetry</p>
          </div>
        </div>

        <div className="flex flex-wrap gap-6 text-sm font-mono">
          <div className="flex items-center gap-2 bg-green-950/30 px-3 py-1.5 rounded border border-green-500/20">
            {isOk ? <CheckCircle className="w-4 h-4 text-green-400" /> : <AlertTriangle className="w-4 h-4 text-yellow-400" />}
            <span className={isOk ? 'text-green-400' : 'text-yellow-400'}>
              SYS:{health.status.toUpperCase()}
            </span>
          </div>

          <div className="flex items-center gap-2 bg-green-950/30 px-3 py-1.5 rounded border border-green-500/20">
            <Database className={`w-4 h-4 ${health.db_connected ? 'text-blue-400' : 'text-red-400'}`} />
            <span className="text-gray-300">
              {health.db_connected ? 'DB:CONNECTED' : 'DB:DISCONNECTED'}
            </span>
          </div>

          <div className="flex items-center gap-2 bg-green-950/30 px-3 py-1.5 rounded border border-green-500/20">
            <span className="text-gray-400">VER:</span>
            <span className="text-gray-200 truncate max-w-[150px]" title={health.db_version || 'Unknown'}>
              {health.db_version ? health.db_version.split(',')[0] : 'Unknown'}
            </span>
          </div>

          <div className="flex items-center gap-2 bg-green-950/30 px-3 py-1.5 rounded border border-green-500/20">
            <Clock className="w-4 h-4 text-purple-400" />
            <span className="text-purple-300">UP:{health.uptime_seconds.toFixed(0)}s</span>
          </div>
        </div>

      </div>
    </header>
  );
}
