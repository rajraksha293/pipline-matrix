'use client';

import { useMigrations } from '@/hooks/usePipeline';
import { CheckCircle2, XCircle, Clock, ArrowRight } from 'lucide-react';

export default function MigrationTimeline() {
  const { migrations, isLoading, isError } = useMigrations();

  if (isLoading) return <div className="text-green-400 font-mono animate-pulse">Scanning migration history...</div>;
  if (isError || !migrations) return <div className="text-red-400 font-mono">Failed to load migration history.</div>;

  return (
    <div className="bg-black/60 border border-green-500/20 p-6 rounded-lg backdrop-blur-md">
      <h2 className="text-xl font-bold text-white mb-6 uppercase tracking-wider flex items-center gap-2">
        <ArrowRight className="w-5 h-5 text-green-400" />
        Migration Sequence
      </h2>
      
      <div className="relative border-l border-green-500/30 ml-4 space-y-8">
        {migrations.map((m) => (
          <div key={m.installed_rank} className="relative pl-6">
            <div className={`absolute -left-2.5 top-0 w-5 h-5 rounded-full flex items-center justify-center bg-black border ${m.success ? 'border-green-500 text-green-400' : 'border-red-500 text-red-500'}`}>
              {m.success ? <CheckCircle2 className="w-4 h-4" /> : <XCircle className="w-4 h-4" />}
            </div>
            
            <div className="flex flex-col md:flex-row md:items-start justify-between gap-4">
              <div>
                <h3 className="text-lg font-bold text-gray-200">
                  <span className="text-green-400 mr-2">[{m.version || 'Base'}]</span>
                  {m.description}
                </h3>
                <p className="text-sm font-mono text-gray-400 mt-1">Script: {m.script}</p>
                <div className="flex gap-4 mt-2 text-xs font-mono">
                  <span className="flex items-center gap-1 text-gray-500">
                    <Clock className="w-3 h-3" />
                    {m.installed_on ? new Date(m.installed_on).toLocaleString() : 'Pending'}
                  </span>
                  {m.execution_time_ms !== null && (
                    <span className="text-purple-400/80">Exec: {m.execution_time_ms}ms</span>
                  )}
                </div>
              </div>
              
              <div className="flex-shrink-0">
                <span className={`px-2 py-1 text-xs font-mono rounded ${m.success ? 'bg-green-900/30 text-green-400 border border-green-500/30' : 'bg-red-900/30 text-red-400 border border-red-500/30'}`}>
                  {m.success ? 'SUCCESS' : 'FAILED'}
                </span>
              </div>
            </div>
          </div>
        ))}
        {migrations.length === 0 && (
          <div className="text-gray-500 italic pl-6">No migrations recorded.</div>
        )}
      </div>
    </div>
  );
}
