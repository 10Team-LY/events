'use client';

import React, { useState } from 'react';
import Link from 'next/link';
import { usePathname } from 'next/navigation';
import {
  LayoutDashboard,
  Activity,
  Users,
  UserCog,
  Calendar,
  Building2,
  CreditCard,
  Receipt,
  MessageSquare,
  Bell,
  Layers,
  Cpu,
  ShieldCheck,
  Settings,
  ChevronDown,
  ChevronRight,
  ShieldAlert
} from 'lucide-react';
import { cn } from '@/lib/utils';

interface NavItem {
  name: string;
  href: string;
  icon: React.ElementType;
}

interface NavSection {
  title: string;
  items: NavItem[];
}

const navSections: NavSection[] = [
  {
    title: 'Dashboard',
    items: [
      { name: 'Platform Overview', href: '/', icon: LayoutDashboard },
      { name: 'System Telemetry', href: '/system-status', icon: Activity },
    ],
  },
  {
    title: 'Business Management',
    items: [
      { name: 'Organizers / Tenants', href: '/organizers', icon: Users },
      { name: 'Platform Users', href: '/users', icon: UserCog },
      { name: 'Events Overview', href: '/events', icon: Calendar },
      { name: 'Venues Overview', href: '/venues', icon: Building2 },
    ],
  },
  {
    title: 'Subscriptions & Finance',
    items: [
      { name: 'Subscriptions', href: '/subscriptions', icon: CreditCard },
      { name: 'Payment Requests', href: '/subscriptions/payments', icon: Receipt },
    ],
  },
  {
    title: 'Communication',
    items: [
      { name: 'WhatsApp Monitor', href: '/communication/whatsapp', icon: MessageSquare },
      { name: 'Push Notifications (FCM)', href: '/communication/notifications', icon: Bell },
    ],
  },
  {
    title: 'Infrastructure & Queues',
    items: [
      { name: 'RabbitMQ Broker', href: '/operations/rabbitmq', icon: Layers },
      { name: 'Celery Workers', href: '/operations/celery', icon: Cpu },
    ],
  },
  {
    title: 'Security & Operations',
    items: [
      { name: 'Audit Logs', href: '/security/audit-logs', icon: ShieldCheck },
      { name: 'Platform Settings', href: '/security/settings', icon: Settings },
    ],
  },
];

export function AdminSidebar() {
  const pathname = usePathname();
  // State for collapsible sections
  const [collapsedSections, setCollapsedSections] = useState<Record<string, boolean>>({});

  const toggleSection = (title: string) => {
    setCollapsedSections((prev) => ({
      ...prev,
      [title]: !prev[title],
    }));
  };

  return (
    <aside className="w-64 bg-white dark:bg-charcoal-850 border-r border-gray-200 dark:border-charcoal-700 flex flex-col shrink-0 min-h-screen transition-colors duration-200">
      {/* Brand Header */}
      <div className="h-16 flex items-center px-6 border-b border-gray-200 dark:border-charcoal-700 gap-3">
        <div className="w-9 h-9 rounded-xl bg-gradient-to-tr from-brand-700 to-brand-500 flex items-center justify-center text-white font-bold shadow-md shadow-brand-500/20">
          GF
        </div>
        <div className="flex flex-col">
          <span className="font-bold text-gray-900 dark:text-charcoal-100 text-base leading-tight tracking-tight">
            GuestFlow
          </span>
          <span className="text-[11px] font-semibold tracking-wider text-brand-600 dark:text-brand-400 uppercase">
            Platform Operations
          </span>
        </div>
      </div>

      {/* Navigation Groups */}
      <div className="flex-1 py-4 px-3 space-y-4 overflow-y-auto">
        {navSections.map((section) => {
          const isCollapsed = collapsedSections[section.title];
          return (
            <div key={section.title} className="space-y-1">
              <button
                type="button"
                onClick={() => toggleSection(section.title)}
                className="w-full flex items-center justify-between px-3 py-1.5 text-[11px] font-bold uppercase tracking-wider text-gray-400 dark:text-charcoal-300 hover:text-gray-700 dark:hover:text-charcoal-100 transition-colors"
              >
                <span>{section.title}</span>
                {isCollapsed ? (
                  <ChevronRight className="w-3.5 h-3.5 text-gray-400" />
                ) : (
                  <ChevronDown className="w-3.5 h-3.5 text-gray-400" />
                )}
              </button>

              {!isCollapsed && (
                <div className="space-y-0.5">
                  {section.items.map((item) => {
                    const isActive = item.href === '/'
                      ? pathname === '/'
                      : pathname === item.href || pathname?.startsWith(`${item.href}/`);
                    const Icon = item.icon;
                    return (
                      <Link
                        key={item.href}
                        href={item.href}
                        className={cn(
                          "flex items-center gap-3 px-3 py-2 rounded-xl font-medium text-xs transition-all duration-150 group",
                          isActive
                            ? "bg-brand-50 text-brand-700 dark:bg-brand-900/30 dark:text-brand-300 shadow-xs font-semibold"
                            : "text-gray-600 dark:text-charcoal-200 hover:bg-gray-100 dark:hover:bg-charcoal-800 hover:text-gray-900 dark:hover:text-charcoal-100"
                        )}
                      >
                        <Icon
                          className={cn(
                            "w-4 h-4 transition-transform duration-150 group-hover:scale-105",
                            isActive
                              ? "text-brand-600 dark:text-brand-400"
                              : "text-gray-400 dark:text-charcoal-300"
                          )}
                        />
                        <span className="flex-1 truncate">{item.name}</span>
                        {isActive && (
                          <div className="w-1.5 h-1.5 rounded-full bg-brand-600 dark:bg-brand-400" />
                        )}
                      </Link>
                    );
                  })}
                </div>
              )}
            </div>
          );
        })}
      </div>

      {/* Footer Info */}
      <div className="p-4 border-t border-gray-200 dark:border-charcoal-700">
        <div className="bg-gray-50 dark:bg-charcoal-800/60 rounded-xl p-3 border border-gray-100 dark:border-charcoal-700/50">
          <div className="flex items-center gap-2 text-xs font-semibold text-gray-700 dark:text-charcoal-100 mb-1">
            <ShieldAlert className="w-3.5 h-3.5 text-amber-500" />
            <span>Root Operations</span>
          </div>
          <p className="text-[11px] text-gray-500 dark:text-charcoal-200 leading-relaxed">
            Multi-tenant PostgreSQL schema registry & Celery infrastructure.
          </p>
        </div>
      </div>
    </aside>
  );
}
