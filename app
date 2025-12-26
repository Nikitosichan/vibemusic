import React, { useState, useEffect, useRef } from 'react';
import { initializeApp } from 'firebase/app';
import { getAuth, signInAnonymously, onAuthStateChanged, signInWithCustomToken } from 'firebase/auth';
import { getFirestore, collection, addDoc, query, orderBy, onSnapshot, serverTimestamp, limit } from 'firebase/firestore';

// --- Icons ---
const Icons = {
    Music: ({ size, className }) => (
        <svg xmlns="http://www.w3.org/2000/svg" width={size} height={size} viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" className={className}>
            <path d="M9 18V5l12-2v13"/><circle cx="6" cy="18" r="3"/><circle cx="18" cy="16" r="3"/>
        </svg>
    ),
    Sparkles: ({ size, className }) => (
        <svg xmlns="http://www.w3.org/2000/svg" width={size} height={size} viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" className={className}>
            <path d="m12 3-1.912 5.813a2 2 0 0 1-1.275 1.275L3 12l5.813 1.912a2 2 0 0 1 1.275 1.275L12 21l1.912-5.813a2 2 0 0 1 1.275-1.275L21 12l-5.813-1.912a2 2 0 0 1-1.275-1.275L12 3Z"/>
        </svg>
    ),
    History: ({ size, className }) => (
        <svg xmlns="http://www.w3.org/2000/svg" width={size} height={size} viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" className={className}>
            <path d="M3 3v5h5"/><path d="M3.05 13A9 9 0 1 0 6 5.3L3 8"/><path d="M12 7v5l4 2"/>
        </svg>
    ),
    PlayCircle: ({ size, className }) => (
        <svg xmlns="http://www.w3.org/2000/svg" width={size} height={size} viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" className={className}>
            <circle cx="12" cy="12" r="10"/><polygon points="10 8 16 12 10 16 10 8"/>
        </svg>
    ),
    RefreshCw: ({ size, className }) => (
        <svg xmlns="http://www.w3.org/2000/svg" width={size} height={size} viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" className={className}>
            <path d="M3 12a9 9 0 0 1 9-9 9.75 9.75 0 0 1 6.74 2.74L21 8"/><path d="M21 3v5h-5"/><path d="M21 12a9 9 0 0 1-9 9 9.75 9.75 0 0 1-6.74-2.74L3 16"/><path d="M8 16H3v5"/>
        </svg>
    ),
    Settings: ({ size, className }) => (
        <svg xmlns="http://www.w3.org/2000/svg" width={size} height={size} viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" className={className}>
            <path d="M12.22 2h-.44a2 2 0 0 0-2 2v.18a2 2 0 0 1-1 1.73l-.43.25a2 2 0 0 1-2 0l-.15-.08a2 2 0 0 0-2.73.73l-.22.38a2 2 0 0 0 .73 2.73l.15.1a2 2 0 0 1 1 1.72v.51a2 2 0 0 1-1 1.74l-.15.09a2 2 0 0 0-.73 2.73l.22.38a2 2 0 0 0 2.73.73l.15-.08a2 2 0 0 1 2 0l.43.25a2 2 0 0 1 1 1.73V20a2 2 0 0 0 2 2h.44a2 2 0 0 0 2-2v-.18a2 2 0 0 1 1-1.73l.43-.25a2 2 0 0 1 2 0l.15.08a2 2 0 0 0 2.73-.73l.22-.39a2 2 0 0 0-.73-2.73l-.15-.08a2 2 0 0 1-1-1.74v-.47a2 2 0 0 1 1-1.74l.15-.09a2 2 0 0 0 .73-2.73l-.22-.35a2 2 0 0 0-2.73-.73l-.15.08a2 2 0 0 1-2 0l-.43-.25a2 2 0 0 1-1-1.73V4a2 2 0 0 0-2-2z"/><circle cx="12" cy="12" r="3"/>
        </svg>
    ),
    Check: ({ size, className }) => (
        <svg xmlns="http://www.w3.org/2000/svg" width={size} height={size} viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" className={className}>
            <polyline points="20 6 9 17 4 12"/>
        </svg>
    )
};

const AVAILABLE_TAGS = [
    "Rock", "Hip-Hop", "Electronic", "Jazz", "Pop", 
    "Indie", "R&B", "Classical", "Metal", "Ambient", "Soul", "Techno"
];

// --- Firebase Initialization ---
let db, auth;
let appId = 'default-app-id';

try {
    const firebaseConfig = JSON.parse(__firebase_config);
    const app = initializeApp(firebaseConfig);
    auth = getAuth(app);
    db = getFirestore(app);
    if (typeof __app_id !== 'undefined') {
        appId = __app_id;
    }
} catch (e) {
    console.error("Firebase init error:", e);
}

// --- Components ---

const LucideIcon = ({ name, size = 24, className }) => {
    const Icon = Icons[name] || Icons.Music;
    return <Icon size={size} className={className} />;
};

const GenreTag = ({ label, selected, onClick }) => (
    <button
        onClick={() => onClick(label)}
        className={`
            px-4 py-2 rounded-full text-sm font-medium transition-all duration-300 ease-out border
            ${selected 
                ? 'bg-purple-600 border-purple-500 text-white shadow-[0_0_15px_rgba(147,51,234,0.5)]' 
                : 'bg-white/5 border-white/10 text-gray-400 hover:bg-white/10 hover:border-white/30 hover:text-white'}
        `}
    >
        {label}
    </button>
);

const SettingsModal = ({ isOpen, onClose, apiKey, setApiKey }) => {
    if (!isOpen) return null;
    return (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/80 backdrop-blur-sm p-4">
            <div className="glass-panel w-full max-w-md p-6 rounded-2xl animate-float" style={{ animation: 'none' }}>
                <h3 className="text-xl font-bold mb-4 flex items-center gap-2">
                    <LucideIcon name="Settings" /> Настройки ИИ
                </h3>
                <p className="text-sm text-gray-400 mb-4">
                    Ключ API сохранен. Мы используем его для генерации уникальных подборок.
                </p>
                <input 
                    type="password" 
                    value={apiKey}
                    onChange={(e) => setApiKey(e.target.value)}
                    placeholder="sk-..."
                    className="w-full bg-black/40 border border-white/10 rounded-lg p-3 text-white mb-4 focus:border-purple-500 outline-none"
                />
                <div className="flex gap-2">
                    <button onClick={onClose} className="flex-1 bg-purple-600 hover:bg-purple-500 py-2 rounded-lg transition-colors font-bold">
                        Сохранить и Закрыть
                    </button>
                </div>
            </div>
        </div>
    );
};

const HistoryDrawer = ({ isOpen, onClose, history, onLoadHistoryItem }) => {
    return (
        <>
            {/* Backdrop */}
            <div 
                className={`fixed inset-0 bg-black/60 backdrop-blur-sm z-40 transition-opacity duration-300 ${isOpen ? 'opacity-100' : 'opacity-0 pointer-events-none'}`}
                onClick={onClose}
            />
            {/* Drawer */}
            <div className={`fixed top-0 right-0 h-full w-80 bg-[#121212] border-l border-white/10 z-50 transform transition-transform duration-300 ease-in-out ${isOpen ? 'translate-x-0' : 'translate-x-full'} overflow-y-auto`}>
                <div className="p-6">
                    <h2 className="text-2xl font-bold mb-6 flex items-center gap-2">
                        <LucideIcon name="History" /> История
                    </h2>
                    
                    {history.length === 0 ? (
                        <p className="text-gray-500 text-sm">История пуста. Сделайте первый запрос!</p>
                    ) : (
                        <div className="space-y-4">
                            {history.map((item) => (
                                <div 
                                    key={item.id} 
                                    onClick={() => { onLoadHistoryItem(item); onClose(); }}
                                    className="bg-white/5 hover:bg-white/10 p-4 rounded-xl cursor-pointer transition-colors border border-white/5 hover:border-purple-500/30 group"
                                >
                                    <div className="text-xs text-purple-400 mb-1 font-semibold">
                                        {item.timestamp?.toDate ? new Date(item.timestamp.toDate()).toLocaleDateString() : 'Недавно'}
                                    </div>
                                    <p className="text-sm text-white line-clamp-2 italic">"{item.userText}"</p>
                                    <div className="flex gap-1 mt-2 flex-wrap">
                                        {item.tags && item.tags.slice(0, 3).map(tag => (
                                            <span key={tag} className="text-[10px] px-1.5 py-0.5 bg-black/30 rounded text-gray-400">{tag}</span>
                                        ))}
                                    </div>
                                    <div className="mt-3 pt-3 border-t border-white/5 flex items-center gap-2">
                                         <div className="flex -space-x-2 overflow-hidden">
                                            {item.results && item.results.slice(0,3).map((res, i) => (
                                                <img key={i} src={res.cover} className="inline-block h-6 w-6 rounded-full ring-2 ring-[#121212]" alt=""/>
                                            ))}
                                         </div>
                                         <span className="text-xs text-gray-500 group-hover:text-white transition-colors">Показать</span>
                                    </div>
                                </div>
                            ))}
                        </div>
                    )}
                </div>
            </div>
        </>
    );
};

const AlbumCard = ({ album, index }) => (
    <div 
        className="glass-panel rounded-2xl p-4 flex flex-col items-center text-center hover:scale-105 transition-transform duration-500 group relative overflow-hidden h-full"
        style={{ animationDelay: `${index * 150}ms` }}
    >
        <div className="absolute inset-0 bg-gradient-to-t from-black/80 to-transparent opacity-0 group-hover:opacity-100 transition-opacity z-10 pointer-events-none"></div>

        <div className="relative w-full aspect-square mb-4 rounded-xl overflow-hidden shadow-2xl bg-black/40">
            {album.cover ? (
                <img 
                    src={album.cover} 
                    alt={album.title}
                    className="w-full h-full object-cover transition-transform duration-700 group-hover:scale-110"
                    onError={(e) => e.target.src = "https://images.unsplash.com/photo-1614613535308-eb5fbd3d2c17?q=80&w=300&auto=format&fit=crop"}
                />
            ) : (
                <div className="w-full h-full flex items-center justify-center bg-gray-800">
                    <LucideIcon name="Music" size={48} className="text-gray-600" />
                </div>
            )}
        </div>

        <h3 className="text-xl font-bold text-white leading-tight mb-1 z-20">{album.title}</h3>
        <p className="text-gray-400 text-sm mb-4 z-20">{album.artist}</p>
        
        {album.reason && (
            <p className="text-xs text-gray-500 mb-4 line-clamp-3 italic z-20">"{album.reason}"</p>
        )}

        <a 
            href={album.link} 
            target="_blank" 
            rel="noopener noreferrer"
            className="mt-auto w-full bg-[#1DB954] hover:bg-[#1ed760] text-black font-bold py-3 px-4 rounded-xl flex items-center justify-center gap-2 transition-colors z-20"
        >
            <LucideIcon name="PlayCircle" size={20} />
            <span>Слушать в Spotify</span>
        </a>
    </div>
);

export default function App() {
    const [step, setStep] = useState('input'); 
    const [selectedTags, setSelectedTags] = useState([]);
    const [userText, setUserText] = useState("");
    const [recommendations, setRecommendations] = useState([]);
    const [apiKey, setApiKey] = useState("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");
    
    const [isSettingsOpen, setIsSettingsOpen] = useState(false);
    const [isHistoryOpen, setIsHistoryOpen] = useState(false);
    const [loadingMessage, setLoadingMessage] = useState("Инициализация...");
    
    // Firebase State
    const [user, setUser] = useState(null);
    const [history, setHistory] = useState([]);

    // 1. Auth Setup
    useEffect(() => {
        const initAuth = async () => {
            if (typeof __initial_auth_token !== 'undefined' && __initial_auth_token) {
                await signInWithCustomToken(auth, __initial_auth_token);
            } else {
                await signInAnonymously(auth);
            }
        };
        initAuth();
        const unsubscribe = onAuthStateChanged(auth, (currentUser) => {
            setUser(currentUser);
        });
        return () => unsubscribe();
    }, []);

    // 2. Database Sync (History)
    useEffect(() => {
        if (!user || !db) return;

        // Path: artifacts/{appId}/users/{userId}/history
        const historyRef = collection(db, 'artifacts', appId, 'users', user.uid, 'history');
        const q = query(historyRef, orderBy('timestamp', 'desc'), limit(20));

        const unsubscribe = onSnapshot(q, (snapshot) => {
            const historyData = snapshot.docs.map(doc => ({
                id: doc.id,
                ...doc.data()
            }));
            setHistory(historyData);
        }, (error) => {
            console.error("Error fetching history:", error);
        });

        return () => unsubscribe();
    }, [user]);

    // Helper: Search iTunes for cover art BUT generate Spotify link
    const fetchAlbumDetails = async (artist, title) => {
        let cover = null;
        try {
            const query = `${artist} ${title}`;
            const response = await fetch(`https://itunes.apple.com/search?term=${encodeURIComponent(query)}&media=music&entity=album&limit=1`);
            const data = await response.json();
            if (data.resultCount > 0) {
                const item = data.results[0];
                cover = item.artworkUrl100.replace('100x100', '600x600');
            }
        } catch (e) { console.error(e); }
        
        const spotifyLink = `https://open.spotify.com/search/${encodeURIComponent(artist + " " + title)}`;
        return { cover, link: spotifyLink };
    };

    const handleGenerate = async () => {
        setStep('loading');
        setLoadingMessage(apiKey ? "Связь с OpenAI..." : "Поиск в демо-базе...");

        // DEMO Fallback
        if (!apiKey) {
            setTimeout(() => {
                alert("Пожалуйста, проверьте API ключ в настройках.");
                setStep('input');
            }, 1000);
            return;
        }

        try {
            const prompt = `
                Ты музыкальный сомелье. Пользователь хочет послушать музыку.
                Жанры: ${selectedTags.join(", ")}.
                Настроение/Контекст: "${userText}".
                
                Предложи ровно 3 альбома, которые идеально подходят. Не банальные, если контекст специфичный.
                Ответ верни ТОЛЬКО в формате JSON (массив объектов):
                [{ "artist": "Artist Name", "title": "Album Title", "reason": "Краткое объяснение (1 предложение) на русском" }]
            `;

            const response = await fetch("https://api.openai.com/v1/chat/completions", {
                method: "POST",
                headers: { "Content-Type": "application/json", "Authorization": `Bearer ${apiKey}` },
                body: JSON.stringify({
                    model: "gpt-3.5-turbo",
                    messages: [{ role: "user", content: prompt }],
                    temperature: 0.7
                })
            });

            if (!response.ok) throw new Error("Ошибка API ключа");

            const data = await response.json();
            const content = data.choices[0].message.content;
            const jsonStr = content.replace(/```json|```/g, '').trim();
            const aiSuggestions = JSON.parse(jsonStr);

            setLoadingMessage("Генерируем ссылки Spotify...");

            const fullAlbums = await Promise.all(aiSuggestions.map(async (album) => {
                const details = await fetchAlbumDetails(album.artist, album.title);
                return { ...album, ...details };
            }));

            // --- SAVE TO FIREBASE ---
            if (user && db) {
                setLoadingMessage("Сохраняем в историю...");
                try {
                    await addDoc(collection(db, 'artifacts', appId, 'users', user.uid, 'history'), {
                        userText,
                        tags: selectedTags,
                        results: fullAlbums,
                        timestamp: serverTimestamp()
                    });
                } catch (err) {
                    console.error("Save to DB failed:", err);
                }
            }

            setRecommendations(fullAlbums);
            setStep('results');

        } catch (error) {
            alert("Ошибка: " + error.message);
            setStep('input');
        }
    };

    const toggleTag = (tag) => {
        if (selectedTags.includes(tag)) {
            setSelectedTags(selectedTags.filter(t => t !== tag));
        } else {
            setSelectedTags([...selectedTags, tag]);
        }
    };

    const handleLoadHistory = (item) => {
        setUserText(item.userText);
        setSelectedTags(item.tags || []);
        setRecommendations(item.results || []);
        setStep('results');
    };

    return (
        <div className="min-h-screen bg-gradient-to-br from-gray-900 via-indigo-950 to-black relative overflow-hidden text-white font-sans">
             <style dangerouslySetInnerHTML={{__html: `
                @import url('https://fonts.googleapis.com/css2?family=Inter:wght@300;400;600;700&display=swap');
                body { font-family: 'Inter', sans-serif; }
                @keyframes float { 0% { transform: translateY(0px); } 50% { transform: translateY(-10px); } 100% { transform: translateY(0px); } }
                .glass-panel { background: rgba(255, 255, 255, 0.05); backdrop-filter: blur(16px); border: 1px solid rgba(255, 255, 255, 0.1); }
                .animate-float { animation: float 6s ease-in-out infinite; }
                /* Custom Scrollbar for Drawer */
                ::-webkit-scrollbar { width: 6px; }
                ::-webkit-scrollbar-track { background: #121212; }
                ::-webkit-scrollbar-thumb { background: #333; border-radius: 3px; }
                ::-webkit-scrollbar-thumb:hover { background: #555; }
            `}} />

            {/* Top Right Controls */}
            <div className="absolute top-4 right-4 z-30 flex gap-2">
                 <button 
                    onClick={() => setIsHistoryOpen(true)}
                    className="p-2 rounded-full bg-white/10 text-gray-400 hover:text-white hover:bg-white/20 transition-all"
                    title="История запросов"
                >
                    <LucideIcon name="History" />
                </button>
                <button 
                    onClick={() => setIsSettingsOpen(true)}
                    className={`p-2 rounded-full transition-all ${apiKey ? 'bg-green-500/20 text-green-400' : 'bg-white/10 text-gray-400 hover:text-white'}`}
                    title="Настройки"
                >
                    <LucideIcon name={apiKey ? "Check" : "Settings"} />
                </button>
            </div>

            <SettingsModal 
                isOpen={isSettingsOpen} 
                onClose={() => setIsSettingsOpen(false)} 
                apiKey={apiKey} 
                setApiKey={setApiKey} 
            />

            <HistoryDrawer 
                isOpen={isHistoryOpen} 
                onClose={() => setIsHistoryOpen(false)} 
                history={history}
                onLoadHistoryItem={handleLoadHistory}
            />

            <div className="max-w-5xl mx-auto px-4 py-8 md:py-16 relative z-10">
                <header className="flex justify-center items-center mb-12">
                    <div className="flex items-center gap-2">
                        <div className="bg-gradient-to-tr from-purple-500 to-pink-500 p-2 rounded-lg">
                            <LucideIcon name="Music" className="text-white" size={24} />
                        </div>
                        <span className="font-bold text-xl tracking-tight">VibeTunes Infinite</span>
                    </div>
                </header>

                <main className="transition-all duration-500">
                    {step === 'input' && (
                        <div className="max-w-2xl mx-auto animate-float">
                            <div className="text-center mb-10">
                                <h1 className="text-4xl md:text-5xl font-bold mb-4 bg-clip-text text-transparent bg-gradient-to-r from-white via-purple-200 to-purple-400">
                                    Музыкальный Оракул
                                </h1>
                                <p className="text-gray-400 text-lg">
                                    {apiKey 
                                        ? "Подключено к OpenAI. База данных активна." 
                                        : "Демо-режим. Подключите API для сохранения истории."}
                                </p>
                            </div>

                            <div className="glass-panel p-6 md:p-8 rounded-3xl shadow-2xl space-y-8">
                                <div>
                                    <label className="block text-sm font-semibold text-gray-300 uppercase tracking-wider mb-3">
                                        Жанры (опционально)
                                    </label>
                                    <div className="flex flex-wrap gap-2">
                                        {AVAILABLE_TAGS.map(tag => (
                                            <GenreTag 
                                                key={tag} 
                                                label={tag} 
                                                selected={selectedTags.includes(tag)}
                                                onClick={toggleTag}
                                            />
                                        ))}
                                    </div>
                                </div>

                                <div>
                                    <label className="block text-sm font-semibold text-gray-300 uppercase tracking-wider mb-3">
                                        Чего душа желает?
                                    </label>
                                    <textarea
                                        value={userText}
                                        onChange={(e) => setUserText(e.target.value)}
                                        placeholder="Например: Японский джаз 70-х для работы или мрачный норвежский эмбиент..."
                                        className="w-full bg-black/20 border border-white/10 rounded-xl p-4 text-white placeholder-gray-500 focus:outline-none focus:border-purple-500 focus:ring-1 focus:ring-purple-500 transition-all resize-none h-32"
                                    />
                                </div>

                                <button
                                    onClick={handleGenerate}
                                    className="w-full group relative overflow-hidden bg-white text-black font-bold text-lg py-4 rounded-xl transition-all hover:shadow-[0_0_40px_rgba(255,255,255,0.3)]"
                                >
                                    <span className="relative z-10 flex items-center justify-center gap-2">
                                        <LucideIcon name="Sparkles" size={20} className="text-purple-600" />
                                        Спросить ИИ
                                    </span>
                                    <div className="absolute inset-0 bg-gradient-to-r from-purple-200 to-blue-200 opacity-0 group-hover:opacity-100 transition-opacity duration-300"></div>
                                </button>
                            </div>
                        </div>
                    )}

                    {step === 'loading' && (
                        <div className="flex flex-col items-center justify-center h-96 text-center space-y-6">
                            <div className="relative w-24 h-24 animate-spin">
                                <div className="absolute inset-0 border-4 border-t-purple-500 border-r-transparent border-b-purple-500 border-l-transparent rounded-full"></div>
                            </div>
                            <h3 className="text-2xl font-bold text-purple-300">{loadingMessage}</h3>
                        </div>
                    )}

                    {step === 'results' && (
                        <div className="space-y-10">
                            <div className="text-center">
                                <h2 className="text-3xl font-bold mb-2">Выбор ИИ</h2>
                                <p className="text-gray-400">Сохранено в вашу историю</p>
                            </div>

                            <div className="grid grid-cols-1 md:grid-cols-3 gap-6 lg:gap-8 h-auto md:h-96">
                                {recommendations.map((album, idx) => (
                                    <AlbumCard key={idx} album={album} index={idx} />
                                ))}
                            </div>

                            <div className="text-center pt-8">
                                <button 
                                    onClick={() => setStep('input')}
                                    className="inline-flex items-center gap-2 text-gray-400 hover:text-white transition-colors border-b border-transparent hover:border-white pb-1"
                                >
                                    <LucideIcon name="RefreshCw" size={16} />
                                    Попробовать другой запрос
                                </button>
                            </div>
                        </div>
                    )}
                </main>
            </div>
        </div>
    );
};
