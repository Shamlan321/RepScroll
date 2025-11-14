import { useState } from 'react';
import { motion } from 'motion/react';
import { Search, ArrowLeft, Instagram, Twitter, Facebook, MessageCircle, Youtube, Music } from 'lucide-react';
import { Button } from './ui/button';
import { Checkbox } from './ui/checkbox';
import { Input } from './ui/input';
import type { Screen } from '../App';

interface AppSelectionProps {
  navigateTo?: (screen: Screen) => void;
  selectedApps?: string[];
  setSelectedApps?: (apps: string[]) => void;
}

const availableApps = [
  { name: 'Instagram', icon: Instagram, color: 'from-purple-600 to-violet-600', popular: true },
  { name: 'Twitter', icon: Twitter, color: 'from-blue-600 to-cyan-600', popular: true },
  { name: 'TikTok', icon: 'T', color: 'from-gray-800 to-gray-900', popular: true },
  { name: 'Facebook', icon: Facebook, color: 'from-blue-700 to-indigo-700', popular: true },
  { name: 'WhatsApp', icon: MessageCircle, color: 'from-green-600 to-emerald-600', popular: false },
  { name: 'YouTube', icon: Youtube, color: 'from-red-600 to-rose-600', popular: true },
  { name: 'Spotify', icon: Music, color: 'from-green-500 to-emerald-500', popular: false },
  { name: 'Snapchat', icon: 'S', color: 'from-yellow-400 to-amber-400', popular: false },
];

export function AppSelection({ navigateTo = () => {}, selectedApps = [], setSelectedApps = () => {} }: AppSelectionProps) {
  const [search, setSearch] = useState('');
  const [selected, setSelected] = useState<string[]>(selectedApps);

  const toggleApp = (appName: string) => {
    if (selected.includes(appName)) {
      setSelected(selected.filter(a => a !== appName));
    } else {
      setSelected([...selected, appName]);
    }
  };

  const handleSave = () => {
    setSelectedApps(selected);
    navigateTo('dashboard');
  };

  const filteredApps = availableApps.filter(app =>
    app.name.toLowerCase().includes(search.toLowerCase())
  );

  const popularApps = filteredApps.filter(app => app.popular);
  const otherApps = filteredApps.filter(app => !app.popular);

  return (
    <div className="min-h-screen bg-gradient-to-br from-indigo-950 via-purple-950 to-violet-950">
      <div className="pb-24">
        {/* Header */}
        <div className="p-6 pb-4">
          <div className="flex items-center gap-4 mb-6">
            <Button
              onClick={() => navigateTo('dashboard')}
              variant="ghost"
              className="text-white hover:bg-white/5 rounded-full w-12 h-12 p-0"
            >
              <ArrowLeft className="w-6 h-6" />
            </Button>
            <h1 className="text-white text-2xl">Select Apps</h1>
          </div>

          {/* Search Bar */}
          <div className="relative">
            <Search className="absolute left-4 top-1/2 -translate-y-1/2 w-5 h-5 text-gray-500" />
            <Input
              value={search}
              onChange={(e) => setSearch(e.target.value)}
              placeholder="Search apps..."
              className="w-full bg-white/5 backdrop-blur-lg border-white/10 rounded-2xl pl-12 pr-4 py-6 text-white placeholder:text-gray-500"
            />
          </div>
        </div>

        <div className="px-6 space-y-6">
          {/* Popular Apps */}
          {popularApps.length > 0 && (
            <div>
              <h2 className="text-gray-500 text-sm mb-3 px-2">POPULAR</h2>
              <div className="space-y-2">
                {popularApps.map((app, index) => (
                  <motion.div
                    key={app.name}
                    className="bg-white/5 backdrop-blur-lg rounded-2xl p-4 border border-white/10"
                    initial={{ opacity: 0, x: -20 }}
                    animate={{ opacity: 1, x: 0 }}
                    transition={{ delay: index * 0.05 }}
                  >
                    <label className="flex items-center gap-4 cursor-pointer">
                      <div className={`w-14 h-14 rounded-xl bg-gradient-to-br ${app.color} flex items-center justify-center flex-shrink-0 shadow-lg`}>
                        {typeof app.icon === 'string' ? (
                          <span className="text-white text-2xl">{app.icon}</span>
                        ) : (
                          <app.icon className="w-7 h-7 text-white" />
                        )}
                      </div>
                      <div className="flex-1">
                        <div className="text-white text-lg">{app.name}</div>
                        <div className="text-gray-500 text-sm">Social Media</div>
                      </div>
                      <Checkbox
                        checked={selected.includes(app.name)}
                        onCheckedChange={() => toggleApp(app.name)}
                        className="border-gray-600 data-[state=checked]:bg-purple-600 data-[state=checked]:border-purple-600"
                      />
                    </label>
                  </motion.div>
                ))}
              </div>
            </div>
          )}

          {/* Other Apps */}
          {otherApps.length > 0 && (
            <div>
              <h2 className="text-gray-500 text-sm mb-3 px-2">ALL APPS</h2>
              <div className="space-y-2">
                {otherApps.map((app, index) => (
                  <motion.div
                    key={app.name}
                    className="bg-white/5 backdrop-blur-lg rounded-2xl p-4 border border-white/10"
                    initial={{ opacity: 0, x: -20 }}
                    animate={{ opacity: 1, x: 0 }}
                    transition={{ delay: (popularApps.length + index) * 0.05 }}
                  >
                    <label className="flex items-center gap-4 cursor-pointer">
                      <div className={`w-14 h-14 rounded-xl bg-gradient-to-br ${app.color} flex items-center justify-center flex-shrink-0 shadow-lg`}>
                        {typeof app.icon === 'string' ? (
                          <span className="text-white text-2xl">{app.icon}</span>
                        ) : (
                          <app.icon className="w-7 h-7 text-white" />
                        )}
                      </div>
                      <div className="flex-1">
                        <div className="text-white text-lg">{app.name}</div>
                        <div className="text-gray-500 text-sm">Social Media</div>
                      </div>
                      <Checkbox
                        checked={selected.includes(app.name)}
                        onCheckedChange={() => toggleApp(app.name)}
                        className="border-gray-600 data-[state=checked]:bg-purple-600 data-[state=checked]:border-purple-600"
                      />
                    </label>
                  </motion.div>
                ))}
              </div>
            </div>
          )}

          {filteredApps.length === 0 && (
            <div className="text-center py-12">
              <p className="text-gray-500">No apps found</p>
            </div>
          )}
        </div>
      </div>

      {/* Fixed Bottom Button */}
      <div className="fixed bottom-0 left-0 right-0 p-6 bg-gradient-to-t from-indigo-950 via-purple-950/95 to-transparent">
        <Button
          onClick={handleSave}
          className="w-full bg-gradient-to-r from-purple-600 to-violet-600 hover:from-purple-700 hover:to-violet-700 text-white py-6 rounded-2xl shadow-xl"
          disabled={selected.length === 0}
        >
          Save Selection ({selected.length})
        </Button>
      </div>
    </div>
  );
}