import useSWR from 'swr';

const fetcher = (url: string) => fetch(url).then((res) => res.json());

const API_URL = process.env.NEXT_PUBLIC_API_URL || 'http://localhost:8000';

export interface HealthResponse {
  status: string;
  db_connected: boolean;
  db_version: string | null;
  applied_migrations: number;
  failed_migrations: number;
  timestamp: string;
  uptime_seconds: number;
}

export interface MigrationRecord {
  installed_rank: number;
  version: string | null;
  description: string;
  type: string;
  script: string;
  checksum: number | null;
  success: boolean;
  installed_on: string | null;
  execution_time_ms: number | null;
}

export interface TableStat {
  table_name: string;
  row_count: number;
  disk_size: string;
}

export async function seedData(type: 'users' | 'products' | 'orders', count: number) {
  const res = await fetch(`${API_URL}/seed`, {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({ type, count }),
  });
  if (!res.ok) {
    const err = await res.json();
    throw new Error(err.detail || 'Failed to inject data');
  }
  return res.json();
}

// Global Polling Interval
const POLLING_INTERVAL = 3000;

export function useHealth() {
  const { data, error, isLoading } = useSWR<HealthResponse>(`${API_URL}/health`, fetcher, {
    refreshInterval: POLLING_INTERVAL,
  });

  return {
    health: data,
    isLoading,
    isError: error,
  };
}

export function useMigrations() {
  const { data, error, isLoading } = useSWR<MigrationRecord[]>(`${API_URL}/migrations`, fetcher, {
    refreshInterval: POLLING_INTERVAL,
  });

  return {
    migrations: data,
    isLoading,
    isError: error,
  };
}

export function useTables() {
  const { data, error, isLoading } = useSWR<TableStat[]>(`${API_URL}/tables`, fetcher, {
    refreshInterval: POLLING_INTERVAL,
  });

  return {
    tables: data,
    isLoading,
    isError: error,
  };
}
