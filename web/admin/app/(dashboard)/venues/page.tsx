'use client';

import React, { useEffect, useState } from 'react';
import { 
  Building2, 
  Search, 
  RefreshCw, 
  MapPin, 
  Calendar, 
  Users, 
  AlertCircle,
  Eye,
  X,
  CheckCircle2
} from 'lucide-react';
import { apiFetch } from '@/lib/api';
import { VenueOverviewItem } from '@/lib/types';

export default function AdminVenuesOverviewPage() {
  const [venues, setVenues] = useState<VenueOverviewItem[]>([]);
  const [search, setSearch] = useState('');
  const [isLoading, setIsLoading] = useState(true);
  const [isRefreshing, setIsRefreshing] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [selectedVenue, setSelectedVenue] = useState<VenueOverviewItem | null>(null);

  const fetchVenues = async () => {
    try {
      setError(null);
      let endpoint = '/public/admin/venues/';
      if (search) {
        endpoint += `?search=${encodeURIComponent(search)}`;
      }
      const res = await apiFetch<{ results: VenueOverviewItem[] } | VenueOverviewItem[]>(endpoint);
      const list = Array.isArray(res) ? res : (res.results || []);
      setVenues(list);
    } catch (err: any) {
      setError(err.message || 'Failed to fetch platform venues.');
    } finally {
      setIsLoading(false);
      setIsRefreshing(false);
    }
  };

  useEffect(() => {
    const timer = setTimeout(() => {
      fetchVenues();
    }, 300);
    return () => clearTimeout(timer);
  }, [search]);

  const handleRefresh = () => {
    setIsRefreshing(true);
    fetchVenues();
  };

  return (
    <div className="space-y-6">
      {/* Header */}
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div>
          <h1 className="text-2xl font-extrabold text-gray-900 dark:text-charcoal-100 tracking-tight">
            Venues & Halls Overview
          </h1>
          <p className="text-sm text-gray-500 dark:text-charcoal-300 mt-1">
            Global directory of all venues, event halls, capacity limits, and map coordinates across tenants
          </p>
        </div>

        <div className="flex items-center gap-3">
          <button
            onClick={handleRefresh}
            disabled={isRefreshing}
            className="flex items-center gap-2 px-3.5 py-2 rounded-xl bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 text-xs font-semibold text-gray-700 dark:text-charcoal-200 hover:bg-gray-50 dark:hover:bg-charcoal-800 transition-colors shadow-sm disabled:opacity-50"
          >
            <RefreshCw className={`w-3.5 h-3.5 ${isRefreshing ? 'animate-spin' : ''}`} />
            <span>Refresh</span>
          </button>
        </div>
      </div>

      {error && (
        <div className="p-4 rounded-xl bg-rose-50 dark:bg-rose-950/40 border border-rose-200 dark:border-rose-900/60 text-xs text-rose-700 dark:text-rose-400 flex items-center gap-2">
          <AlertCircle className="w-4 h-4 shrink-0" />
          <span>{error}</span>
        </div>
      )}

      {/* Search Bar */}
      <div className="bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 rounded-2xl p-4 shadow-sm flex items-center justify-between">
        <div className="relative w-full sm:w-80">
          <Search className="w-4 h-4 text-gray-400 absolute left-3.5 top-1/2 -translate-y-1/2" />
          <input
            type="text"
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            placeholder="Search venue name, city, or organizer..."
            className="w-full pl-9 pr-4 py-2 rounded-xl bg-gray-50 dark:bg-charcoal-800 border border-gray-200 dark:border-charcoal-700 text-xs text-gray-900 dark:text-charcoal-100 focus:outline-none focus:ring-2 focus:ring-brand-500/30 focus:border-brand-500 transition-all"
          />
        </div>

        <span className="text-xs text-gray-500 dark:text-charcoal-300 font-mono">
          Total Venues: {venues.length}
        </span>
      </div>

      {/* Venues Table */}
      <div className="bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 rounded-2xl shadow-sm overflow-hidden">
        <div className="overflow-x-auto">
          <table className="w-full text-left border-collapse">
            <thead>
              <tr className="border-b border-gray-100 dark:border-charcoal-700 bg-gray-50/50 dark:bg-charcoal-800/30 text-[11px] font-semibold text-gray-500 dark:text-charcoal-300 uppercase tracking-wider">
                <th className="py-3 px-6">Venue Name</th>
                <th className="py-3 px-6">City & Address</th>
                <th className="py-3 px-6">Capacity</th>
                <th className="py-3 px-6">Map Location</th>
                <th className="py-3 px-6">Organizer & Schema</th>
                <th className="py-3 px-6">Linked Events</th>
                <th className="py-3 px-6 text-right">Inspect</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-gray-100 dark:divide-charcoal-700 text-xs text-gray-700 dark:text-charcoal-200">
              {isLoading ? (
                <tr>
                  <td colSpan={7} className="py-12 text-center text-gray-400">
                    Loading cross-tenant venues...
                  </td>
                </tr>
              ) : venues.length === 0 ? (
                <tr>
                  <td colSpan={7} className="py-12 text-center text-gray-400">
                    No venues found.
                  </td>
                </tr>
              ) : (
                venues.map((v) => (
                  <tr key={v.id} className="hover:bg-gray-50/60 dark:hover:bg-charcoal-800/40 transition-colors">
                    <td className="py-4 px-6 font-bold text-gray-900 dark:text-charcoal-100">
                      <div className="flex items-center gap-2">
                        <Building2 className="w-4 h-4 text-brand-600 dark:text-brand-400 shrink-0" />
                        <span>{v.name}</span>
                      </div>
                    </td>

                    <td className="py-4 px-6 text-gray-600 dark:text-charcoal-200">
                      <div>
                        <span className="font-semibold text-gray-900 dark:text-charcoal-100">{v.city || '—'}</span>
                        {v.address && <span className="text-[11px] text-gray-400 block truncate max-w-[200px]">{v.address}</span>}
                      </div>
                    </td>

                    <td className="py-4 px-6 font-mono font-bold text-gray-900 dark:text-charcoal-100">
                      {v.capacity ? `${v.capacity.toLocaleString()} guests` : 'Unlimited'}
                    </td>

                    <td className="py-4 px-6">
                      {v.has_location ? (
                        <span className="inline-flex items-center gap-1 text-[10px] font-semibold text-emerald-600 dark:text-emerald-400 bg-emerald-50 dark:bg-emerald-950/40 px-2 py-0.5 rounded-full">
                          <CheckCircle2 className="w-3 h-3" />
                          <span>Pinned</span>
                        </span>
                      ) : (
                        <span className="text-[10px] text-amber-600 dark:text-amber-400 bg-amber-50 dark:bg-amber-950/40 px-2 py-0.5 rounded-full font-medium">
                          No GPS
                        </span>
                      )}
                    </td>

                    <td className="py-4 px-6">
                      <div className="flex flex-col">
                        <span className="font-semibold text-gray-900 dark:text-charcoal-100">{v.organizer_name}</span>
                        <code className="text-[10px] font-mono text-brand-600 dark:text-brand-400">{v.schema_name}</code>
                      </div>
                    </td>

                    <td className="py-4 px-6 font-mono font-bold text-brand-600 dark:text-brand-400">
                      {v.events_count} events
                    </td>

                    <td className="py-4 px-6 text-right">
                      <button
                        onClick={() => setSelectedVenue(v)}
                        className="p-1.5 rounded-lg text-gray-500 hover:text-gray-900 dark:text-charcoal-300 dark:hover:text-charcoal-100 hover:bg-gray-100 dark:hover:bg-charcoal-800 transition-colors"
                        title="Inspect Venue"
                      >
                        <Eye className="w-4 h-4" />
                      </button>
                    </td>
                  </tr>
                ))
              )}
            </tbody>
          </table>
        </div>
      </div>

      {/* Inspect Modal */}
      {selectedVenue && (
        <div className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-black/60 backdrop-blur-sm animate-in fade-in duration-150">
          <div className="w-full max-w-md bg-white dark:bg-charcoal-850 rounded-2xl border border-gray-200 dark:border-charcoal-700 shadow-2xl p-6 space-y-5">
            <div className="flex items-center justify-between pb-3 border-b border-gray-100 dark:border-charcoal-700">
              <h3 className="text-base font-bold text-gray-900 dark:text-charcoal-100">
                Venue Details
              </h3>
              <button
                onClick={() => setSelectedVenue(null)}
                className="p-1.5 rounded-lg text-gray-400 hover:text-gray-600 dark:hover:text-charcoal-200 hover:bg-gray-100 dark:hover:bg-charcoal-800 transition-colors"
              >
                <X className="w-4 h-4" />
              </button>
            </div>

            <div className="space-y-4 text-xs">
              <div className="p-3.5 rounded-xl bg-gray-50 dark:bg-charcoal-800 border border-gray-100 dark:border-charcoal-700">
                <span className="text-gray-400 font-medium">Venue Name</span>
                <p className="text-base font-bold text-gray-900 dark:text-charcoal-100 mt-0.5">
                  {selectedVenue.name}
                </p>
              </div>

              <div className="grid grid-cols-2 gap-3">
                <div className="p-3 rounded-xl bg-gray-50 dark:bg-charcoal-800 border border-gray-100 dark:border-charcoal-700">
                  <span className="text-gray-400 font-medium">City</span>
                  <p className="font-semibold text-gray-900 dark:text-charcoal-100 mt-1">
                    {selectedVenue.city || '—'}
                  </p>
                </div>
                <div className="p-3 rounded-xl bg-gray-50 dark:bg-charcoal-800 border border-gray-100 dark:border-charcoal-700">
                  <span className="text-gray-400 font-medium">Capacity</span>
                  <p className="font-mono font-bold text-gray-900 dark:text-charcoal-100 mt-1">
                    {selectedVenue.capacity ? `${selectedVenue.capacity} guests` : 'Unlimited'}
                  </p>
                </div>
              </div>

              <div className="p-3 rounded-xl bg-gray-50 dark:bg-charcoal-800 border border-gray-100 dark:border-charcoal-700">
                <span className="text-gray-400 font-medium">Address</span>
                <p className="text-xs text-gray-900 dark:text-charcoal-100 mt-1">
                  {selectedVenue.address || 'No street address specified.'}
                </p>
              </div>

              <div className="grid grid-cols-2 gap-3">
                <div className="p-3 rounded-xl bg-gray-50 dark:bg-charcoal-800 border border-gray-100 dark:border-charcoal-700">
                  <span className="text-gray-400 font-medium">Organizer</span>
                  <p className="font-semibold text-gray-900 dark:text-charcoal-100 mt-1">
                    {selectedVenue.organizer_name}
                  </p>
                </div>
                <div className="p-3 rounded-xl bg-gray-50 dark:bg-charcoal-800 border border-gray-100 dark:border-charcoal-700">
                  <span className="text-gray-400 font-medium">Linked Events</span>
                  <p className="font-mono font-bold text-brand-600 dark:text-brand-400 mt-1">
                    {selectedVenue.events_count} events
                  </p>
                </div>
              </div>
            </div>

            <div className="pt-3 border-t border-gray-100 dark:border-charcoal-700 flex justify-end">
              <button
                type="button"
                onClick={() => setSelectedVenue(null)}
                className="px-4 py-2 rounded-xl bg-gray-900 dark:bg-charcoal-700 text-white text-xs font-semibold hover:bg-black transition-colors"
              >
                Close
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
}

