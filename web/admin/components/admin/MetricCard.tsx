import React from 'react';
import { cn } from '@/lib/utils';

interface MetricCardProps {
  title: string;
  value: string | number;
  subtitle?: string;
  icon: React.ElementType;
  trend?: string;
  trendType?: 'positive' | 'negative' | 'neutral';
  color?: 'brand' | 'emerald' | 'amber' | 'rose' | 'blue';
}

const colorStyles = {
  brand: {
    bg: 'bg-brand-50 dark:bg-brand-900/30 text-brand-600 dark:text-brand-400 border-brand-100 dark:border-brand-800/40',
  },
  emerald: {
    bg: 'bg-emerald-50 dark:bg-emerald-900/30 text-emerald-600 dark:text-emerald-400 border-emerald-100 dark:border-emerald-800/40',
  },
  amber: {
    bg: 'bg-amber-50 dark:bg-amber-900/30 text-amber-600 dark:text-amber-400 border-amber-100 dark:border-amber-800/40',
  },
  rose: {
    bg: 'bg-rose-50 dark:bg-rose-900/30 text-rose-600 dark:text-rose-400 border-rose-100 dark:border-rose-800/40',
  },
  blue: {
    bg: 'bg-blue-50 dark:bg-blue-900/30 text-blue-600 dark:text-blue-400 border-blue-100 dark:border-blue-800/40',
  },
};

export function MetricCard({
  title,
  value,
  subtitle,
  icon: Icon,
  trend,
  trendType = 'neutral',
  color = 'brand',
}: MetricCardProps) {
  const currentStyle = colorStyles[color];

  return (
    <div className="bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 rounded-2xl p-6 shadow-sm hover:shadow-card dark:hover:shadow-card-dark transition-all duration-200">
      <div className="flex items-center justify-between mb-4">
        <span className="text-xs font-semibold text-gray-500 dark:text-charcoal-200 uppercase tracking-wider">
          {title}
        </span>
        <div className={cn("p-2.5 rounded-xl border", currentStyle.bg)}>
          <Icon className="w-5 h-5" />
        </div>
      </div>

      <div className="flex items-baseline gap-3">
        <span className="text-3xl font-extrabold text-gray-900 dark:text-charcoal-100 tracking-tight">
          {value}
        </span>
        {trend && (
          <span
            className={cn(
              "text-xs font-semibold px-2 py-0.5 rounded-full",
              trendType === 'positive' && "bg-emerald-50 dark:bg-emerald-950/40 text-emerald-600 dark:text-emerald-400",
              trendType === 'negative' && "bg-rose-50 dark:bg-rose-950/40 text-rose-600 dark:text-rose-400",
              trendType === 'neutral' && "bg-gray-100 dark:bg-charcoal-800 text-gray-600 dark:text-charcoal-200"
            )}
          >
            {trend}
          </span>
        )}
      </div>

      {subtitle && (
        <p className="mt-2 text-xs text-gray-500 dark:text-charcoal-300">
          {subtitle}
        </p>
      )}
    </div>
  );
}

