#!/bin/bash

echo ""
echo "🐦 =================================="
echo "   FLUFFY BIRD - Project Setup"
echo "================================== 🐦"
echo ""

# ---- Step 1: Create Expo project ----
echo "📦 Step 1: Creating Expo project..."
npx create-expo-app@latest fluffy-bird --template blank-typescript
cd fluffy-bird

echo ""
echo "📦 Step 2: Installing dependencies..."
npx expo install react-native-reanimated
npx expo install react-native-gesture-handler
npx expo install expo-av
npx expo install expo-linear-gradient
npx expo install @react-native-async-storage/async-storage
npx expo install expo-status-bar

echo ""
echo "📁 Step 3: Creating folder structure..."
mkdir -p src/screens
mkdir -p src/components/bird
mkdir -p src/components/ui
mkdir -p src/navigation
mkdir -p src/hooks
mkdir -p src/store
mkdir -p src/constants
mkdir -p assets/sounds
mkdir -p assets/images

echo ""
echo "📝 Step 4: Writing source files..."

# ---- CONSTANTS ----
cat > src/constants/colors.ts << 'EOF'
export const COLORS = {
  skyBlue: '#87CEEB',
  skyLight: '#B8E4F9',
  grassGreen: '#5DBB63',
  pipeGreen: '#2ECC71',
  pipeDark: '#27AE60',
  birdPurple: '#9B59B6',
  birdYellow: '#F1C40F',
  birdBlue: '#3498DB',
  birdPink: '#E91E8C',
  gold: '#FFD700',
  white: '#FFFFFF',
  darkBlue: '#1A237E',
  buttonGreen: '#4CAF50',
  buttonBlue: '#2196F3',
  buttonOrange: '#FF9800',
};
EOF

cat > src/constants/gameConfig.ts << 'EOF'
import { Dimensions } from 'react-native';

const { width, height } = Dimensions.get('window');

export const SCREEN = { width, height };

export const GAME = {
  gravity: 0.5,
  flapVelocity: -9,
  pipeSpeed: 3,
  pipeGap: 160,
  pipeWidth: 70,
  pipeSpawnInterval: 2200,
  birdSize: 50,
  birdX: width * 0.25,
  groundHeight: 80,
};
EOF

# ---- GAME STORE ----
cat > src/store/gameStore.ts << 'EOF'
import AsyncStorage from '@react-native-async-storage/async-storage';
import { create } from 'zustand';

interface GameStore {
  score: number;
  bestScore: number;
  coins: number;
  gems: number;
  selectedBird: string;
  gameState: 'idle' | 'playing' | 'dead' | 'paused';
  setScore: (score: number) => void;
  setBestScore: (score: number) => void;
  setCoins: (coins: number) => void;
  setGameState: (state: 'idle' | 'playing' | 'dead' | 'paused') => void;
  setSelectedBird: (bird: string) => void;
  loadSavedData: () => Promise<void>;
}

export const useGameStore = create<GameStore>((set) => ({
  score: 0,
  bestScore: 0,
  coins: 1250,
  gems: 80,
  selectedBird: 'purple',
  gameState: 'idle',
  setScore: (score) => set({ score }),
  setBestScore: async (score) => {
    set({ bestScore: score });
    await AsyncStorage.setItem('bestScore', String(score));
  },
  setCoins: (coins) => set({ coins }),
  setGameState: (gameState) => set({ gameState }),
  setSelectedBird: (selectedBird) => set({ selectedBird }),
  loadSavedData: async () => {
    const best = await AsyncStorage.getItem('bestScore');
    if (best) set({ bestScore: parseInt(best) });
  },
}));
EOF

# ---- BIRD COMPONENT ----
cat > src/components/bird/FluffyBird.tsx << 'EOF'
import React, { useEffect } from 'react';
import { View, StyleSheet } from 'react-native';
import Animated, {
  useAnimatedStyle,
  useSharedValue,
  withSpring,
  interpolate,
} from 'react-native-reanimated';

interface Props {
  birdY: Animated.SharedValue<number>;
  velocity: Animated.SharedValue<number>;
  color?: string;
}

export default function FluffyBird({ birdY, velocity, color = '#9B59B6' }: Props) {
  const animatedStyle = useAnimatedStyle(() => {
    const rotate = interpolate(velocity.value, [-12, 0, 8], [-30, 0, 45]);
    return {
      transform: [
        { translateY: birdY.value },
        { rotate: `${rotate}deg` },
      ],
    };
  });

  return (
    <Animated.View style={[styles.container, animatedStyle]}>
      {/* Fluffy body back layer */}
      <View style={[styles.bodyBack, { backgroundColor: color, opacity: 0.6 }]} />
      {/* Main body */}
      <View style={[styles.body, { backgroundColor: color }]}>
        {/* Eye white */}
        <View style={styles.eyeWhite}>
          <View style={styles.eyePupil} />
        </View>
        {/* Beak */}
        <View style={styles.beak} />
      </View>
      {/* Wing */}
      <View style={[styles.wing, { backgroundColor: color, opacity: 0.8 }]} />
    </Animated.View>
  );
}

const styles = StyleSheet.create({
  container: {
    width: 50,
    height: 50,
    position: 'absolute',
    left: '25%',
  },
  bodyBack: {
    position: 'absolute',
    width: 54,
    height: 54,
    borderRadius: 27,
    top: -2,
    left: -2,
  },
  body: {
    width: 50,
    height: 50,
    borderRadius: 25,
    justifyContent: 'center',
    alignItems: 'center',
    overflow: 'hidden',
  },
  eyeWhite: {
    position: 'absolute',
    top: 10,
    right: 8,
    width: 18,
    height: 18,
    borderRadius: 9,
    backgroundColor: '#fff',
    justifyContent: 'center',
    alignItems: 'center',
  },
  eyePupil: {
    width: 10,
    height: 10,
    borderRadius: 5,
    backgroundColor: '#1a1a2e',
  },
  beak: {
    position: 'absolute',
    right: -4,
    top: 22,
    width: 14,
    height: 10,
    backgroundColor: '#FF9800',
    borderRadius: 3,
  },
  wing: {
    position: 'absolute',
    bottom: 8,
    left: 4,
    width: 20,
    height: 14,
    borderRadius: 8,
  },
});
EOF

# ---- PIPE COMPONENT ----
cat > src/components/ui/Pipe.tsx << 'EOF'
import React from 'react';
import { View, StyleSheet, Dimensions } from 'react-native';
import Animated, { useAnimatedStyle } from 'react-native-reanimated';

const { height } = Dimensions.get('window');

interface Props {
  pipeX: Animated.SharedValue<number>;
  topHeight: number;
  gapSize: number;
  pipeWidth: number;
}

export default function Pipe({ pipeX, topHeight, gapSize, pipeWidth }: Props) {
  const animStyle = useAnimatedStyle(() => ({
    transform: [{ translateX: pipeX.value }],
  }));

  return (
    <Animated.View style={[styles.container, animStyle]}>
      {/* Top pipe */}
      <View style={[styles.pipe, { height: topHeight, top: 0 }]}>
        <View style={styles.pipeCap} />
        <View style={styles.pipeBody} />
      </View>
      {/* Bottom pipe */}
      <View style={[styles.pipe, { top: topHeight + gapSize, bottom: 0 }]}>
        <View style={styles.pipeBody} />
        <View style={styles.pipeCapBottom} />
      </View>
    </Animated.View>
  );
}

const styles = StyleSheet.create({
  container: {
    position: 'absolute',
    top: 0,
    bottom: 0,
    width: 70,
  },
  pipe: {
    position: 'absolute',
    width: 70,
    backgroundColor: '#2ECC71',
    overflow: 'hidden',
  },
  pipeBody: {
    flex: 1,
    backgroundColor: '#27AE60',
    marginHorizontal: 4,
  },
  pipeCap: {
    height: 20,
    backgroundColor: '#2ECC71',
    borderTopLeftRadius: 4,
    borderTopRightRadius: 4,
    marginBottom: 2,
  },
  pipeCapBottom: {
    height: 20,
    backgroundColor: '#2ECC71',
    borderBottomLeftRadius: 4,
    borderBottomRightRadius: 4,
    marginTop: 2,
  },
});
EOF

# ---- HUD COMPONENT ----
cat > src/components/ui/HUD.tsx << 'EOF'
import React from 'react';
import { View, Text, StyleSheet, TouchableOpacity } from 'react-native';

interface Props {
  score: number;
  bestScore: number;
  coins: number;
  gems: number;
  onPause: () => void;
}

export default function HUD({ score, bestScore, coins, gems, onPause }: Props) {
  return (
    <View style={styles.container} pointerEvents="box-none">
      {/* Top bar */}
      <View style={styles.topBar}>
        <TouchableOpacity style={styles.pauseBtn} onPress={onPause}>
          <Text style={styles.pauseIcon}>⏸</Text>
        </TouchableOpacity>
        <View style={styles.scoreBox}>
          <Text style={styles.scoreNum}>{score}</Text>
          <Text style={styles.bestText}>BEST: {bestScore}</Text>
        </View>
        <View style={styles.currency}>
          <Text style={styles.currencyText}>🪙 {coins}</Text>
          <Text style={styles.currencyText}>💎 {gems}</Text>
        </View>
      </View>
    </View>
  );
}

const styles = StyleSheet.create({
  container: {
    position: 'absolute',
    top: 0, left: 0, right: 0, bottom: 0,
  },
  topBar: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    alignItems: 'center',
    paddingTop: 50,
    paddingHorizontal: 16,
  },
  pauseBtn: {
    width: 40, height: 40,
    backgroundColor: 'rgba(255,255,255,0.9)',
    borderRadius: 20,
    justifyContent: 'center',
    alignItems: 'center',
  },
  pauseIcon: { fontSize: 18 },
  scoreBox: { alignItems: 'center' },
  scoreNum: {
    fontSize: 36,
    fontWeight: '800',
    color: '#fff',
    textShadowColor: 'rgba(0,0,0,0.4)',
    textShadowOffset: { width: 2, height: 2 },
    textShadowRadius: 4,
  },
  bestText: { fontSize: 12, color: '#fff', opacity: 0.8 },
  currency: { gap: 4 },
  currencyText: {
    fontSize: 14,
    fontWeight: '700',
    color: '#fff',
    textShadowColor: 'rgba(0,0,0,0.3)',
    textShadowOffset: { width: 1, height: 1 },
    textShadowRadius: 2,
  },
});
EOF

# ---- MAIN MENU SCREEN ----
cat > src/screens/MainMenuScreen.tsx << 'EOF'
import React, { useEffect, useRef } from 'react';
import {
  View, Text, TouchableOpacity, StyleSheet,
  Dimensions, Animated, StatusBar, Image,
} from 'react-native';
import { LinearGradient } from 'expo-linear-gradient';
import { useGameStore } from '../store/gameStore';

const { width, height } = Dimensions.get('window');

interface Props {
  onPlay: () => void;
  onSkins: () => void;
  onCollection: () => void;
  onShop: () => void;
}

export default function MainMenuScreen({ onPlay, onSkins, onCollection, onShop }: Props) {
  const { coins, gems, bestScore } = useGameStore();

  const floatAnim = useRef(new Animated.Value(0)).current;
  const fadeAnim = useRef(new Animated.Value(0)).current;

  useEffect(() => {
    // Bird floating animation
    Animated.loop(
      Animated.sequence([
        Animated.timing(floatAnim, { toValue: -14, duration: 1000, useNativeDriver: true }),
        Animated.timing(floatAnim, { toValue: 0, duration: 1000, useNativeDriver: true }),
      ])
    ).start();

    // Fade in on mount
    Animated.timing(fadeAnim, {
      toValue: 1, duration: 600, useNativeDriver: true,
    }).start();
  }, []);

  return (
    <LinearGradient colors={['#87CEEB', '#B8E4F9', '#E8F5E9']} style={styles.container}>
      <StatusBar barStyle="dark-content" />

      {/* Top currency bar */}
      <View style={styles.topBar}>
        <View style={styles.currencyPill}>
          <Text style={styles.currencyIcon}>⚡</Text>
          <Text style={styles.currencyLabel}>5 MAX</Text>
        </View>
        <View style={styles.currencyPill}>
          <Text style={styles.currencyIcon}>🪙</Text>
          <Text style={styles.currencyLabel}>{coins}</Text>
        </View>
        <View style={styles.currencyPill}>
          <Text style={styles.currencyIcon}>💎</Text>
          <Text style={styles.currencyLabel}>{gems}</Text>
        </View>
        <TouchableOpacity style={styles.settingsBtn}>
          <Text style={styles.settingsIcon}>⚙️</Text>
        </TouchableOpacity>
      </View>

      {/* Logo */}
      <Animated.View style={[styles.logoArea, { opacity: fadeAnim }]}>
        <View style={styles.logoBox}>
          <Text style={styles.logoTextFluffy}>FLUFFY</Text>
          <Text style={styles.logoTextBird}>BIRD</Text>
        </View>
      </Animated.View>

      {/* Floating bird */}
      <Animated.View style={[styles.birdWrapper, { transform: [{ translateY: floatAnim }] }]}>
        <View style={styles.birdBody}>
          <View style={styles.birdBodyBack} />
          <View style={styles.birdEyeWhite}>
            <View style={styles.birdEyePupil} />
          </View>
          <View style={styles.birdBeak} />
          <View style={styles.birdWing} />
        </View>
        {/* Shadow */}
        <View style={styles.birdShadow} />
      </Animated.View>

      {/* Buttons */}
      <Animated.View style={[styles.buttonsArea, { opacity: fadeAnim }]}>
        <TouchableOpacity style={styles.playButton} onPress={onPlay} activeOpacity={0.85}>
          <LinearGradient colors={['#56C568', '#2ECC71', '#27AE60']} style={styles.playGradient}>
            <Text style={styles.playText}>PLAY</Text>
          </LinearGradient>
        </TouchableOpacity>

        <TouchableOpacity style={styles.menuButton} onPress={onSkins} activeOpacity={0.85}>
          <LinearGradient colors={['#5DADE2', '#2E86C1']} style={styles.menuGradient}>
            <Text style={styles.menuText}>SKINS</Text>
          </LinearGradient>
        </TouchableOpacity>

        <TouchableOpacity style={styles.menuButton} onPress={onCollection} activeOpacity={0.85}>
          <LinearGradient colors={['#A569BD', '#8E44AD']} style={styles.menuGradient}>
            <Text style={styles.menuText}>COLLECTION</Text>
          </LinearGradient>
        </TouchableOpacity>

        <TouchableOpacity style={styles.menuButton} onPress={onShop} activeOpacity={0.85}>
          <LinearGradient colors={['#F5A623', '#E67E22']} style={styles.menuGradient}>
            <Text style={styles.menuText}>SHOP</Text>
          </LinearGradient>
        </TouchableOpacity>
      </Animated.View>

      {/* Bottom nav */}
      <View style={styles.bottomNav}>
        {['📅 DAILY', '🎯 MISSIONS', '🏆 RANKING', '📬 INBOX'].map((item) => (
          <TouchableOpacity key={item} style={styles.navItem}>
            <Text style={styles.navText}>{item}</Text>
          </TouchableOpacity>
        ))}
      </View>
    </LinearGradient>
  );
}

const styles = StyleSheet.create({
  container: { flex: 1 },
  topBar: {
    flexDirection: 'row',
    justifyContent: 'flex-end',
    alignItems: 'center',
    paddingTop: 50,
    paddingHorizontal: 16,
    gap: 8,
  },
  currencyPill: {
    flexDirection: 'row',
    alignItems: 'center',
    backgroundColor: 'rgba(255,255,255,0.85)',
    borderRadius: 20,
    paddingHorizontal: 10,
    paddingVertical: 5,
    gap: 4,
  },
  currencyIcon: { fontSize: 14 },
  currencyLabel: { fontSize: 13, fontWeight: '700', color: '#1a237e' },
  settingsBtn: {
    width: 36, height: 36,
    backgroundColor: 'rgba(255,255,255,0.85)',
    borderRadius: 18,
    justifyContent: 'center',
    alignItems: 'center',
  },
  settingsIcon: { fontSize: 18 },
  logoArea: {
    alignItems: 'center',
    marginTop: 16,
  },
  logoBox: {
    backgroundColor: 'rgba(255,255,255,0.3)',
    borderRadius: 20,
    paddingHorizontal: 32,
    paddingVertical: 10,
    borderWidth: 3,
    borderColor: 'rgba(255,255,255,0.7)',
    alignItems: 'center',
  },
  logoTextFluffy: {
    fontSize: 42,
    fontWeight: '900',
    color: '#fff',
    textShadowColor: '#1A237E',
    textShadowOffset: { width: 3, height: 3 },
    textShadowRadius: 0,
    letterSpacing: 2,
  },
  logoTextBird: {
    fontSize: 48,
    fontWeight: '900',
    color: '#FFD700',
    textShadowColor: '#E65100',
    textShadowOffset: { width: 3, height: 3 },
    textShadowRadius: 0,
    letterSpacing: 4,
  },
  birdWrapper: {
    alignItems: 'center',
    marginTop: 20,
    marginBottom: 10,
  },
  birdBody: {
    width: 120,
    height: 120,
    borderRadius: 60,
    backgroundColor: '#9B59B6',
    justifyContent: 'center',
    alignItems: 'center',
    shadowColor: '#6C3483',
    shadowOffset: { width: 0, height: 8 },
    shadowOpacity: 0.4,
    shadowRadius: 12,
    elevation: 12,
  },
  birdBodyBack: {
    position: 'absolute',
    width: 130,
    height: 130,
    borderRadius: 65,
    backgroundColor: '#8E44AD',
    opacity: 0.4,
    top: -5, left: -5,
  },
  birdEyeWhite: {
    position: 'absolute',
    top: 28,
    right: 22,
    width: 36,
    height: 36,
    borderRadius: 18,
    backgroundColor: '#fff',
    justifyContent: 'center',
    alignItems: 'center',
  },
  birdEyePupil: {
    width: 20,
    height: 20,
    borderRadius: 10,
    backgroundColor: '#1a1a2e',
  },
  birdBeak: {
    position: 'absolute',
    right: 10,
    top: 56,
    width: 28,
    height: 20,
    backgroundColor: '#FF9800',
    borderRadius: 6,
  },
  birdWing: {
    position: 'absolute',
    bottom: 24,
    left: 12,
    width: 44,
    height: 30,
    backgroundColor: '#8E44AD',
    borderRadius: 16,
    opacity: 0.8,
  },
  birdShadow: {
    width: 80,
    height: 16,
    backgroundColor: 'rgba(0,0,0,0.15)',
    borderRadius: 40,
    marginTop: 8,
  },
  buttonsArea: {
    paddingHorizontal: 40,
    gap: 10,
  },
  playButton: {
    borderRadius: 16,
    overflow: 'hidden',
    shadowColor: '#27AE60',
    shadowOffset: { width: 0, height: 6 },
    shadowOpacity: 0.5,
    shadowRadius: 8,
    elevation: 10,
  },
  playGradient: {
    paddingVertical: 18,
    alignItems: 'center',
    borderRadius: 16,
  },
  playText: {
    fontSize: 26,
    fontWeight: '900',
    color: '#fff',
    letterSpacing: 4,
    textShadowColor: 'rgba(0,0,0,0.2)',
    textShadowOffset: { width: 0, height: 2 },
    textShadowRadius: 4,
  },
  menuButton: {
    borderRadius: 12,
    overflow: 'hidden',
    shadowColor: '#000',
    shadowOffset: { width: 0, height: 4 },
    shadowOpacity: 0.3,
    shadowRadius: 6,
    elevation: 6,
  },
  menuGradient: {
    paddingVertical: 14,
    alignItems: 'center',
    borderRadius: 12,
  },
  menuText: {
    fontSize: 18,
    fontWeight: '800',
    color: '#fff',
    letterSpacing: 2,
  },
  bottomNav: {
    flexDirection: 'row',
    justifyContent: 'space-around',
    paddingVertical: 16,
    paddingBottom: 30,
    marginTop: 'auto',
    backgroundColor: 'rgba(255,255,255,0.3)',
    borderTopWidth: 1,
    borderTopColor: 'rgba(255,255,255,0.5)',
  },
  navItem: { alignItems: 'center' },
  navText: { fontSize: 11, fontWeight: '600', color: '#1a237e' },
});
EOF

# ---- ONBOARDING SCREEN ----
cat > src/screens/OnboardingScreen.tsx << 'EOF'
import React, { useState, useRef } from 'react';
import {
  View, Text, TouchableOpacity, StyleSheet,
  Dimensions, Animated,
} from 'react-native';
import { LinearGradient } from 'expo-linear-gradient';

const { width, height } = Dimensions.get('window');

interface Props {
  onDone: () => void;
}

const SLIDES = [
  {
    id: 0,
    emoji: '🐦',
    birdColor: '#F1C40F',
    title: 'WELCOME!',
    desc: 'Help the fluffy birds fly as far as possible!',
  },
  {
    id: 1,
    emoji: '👆',
    birdColor: '#9B59B6',
    title: 'TAP TO FLAP',
    desc: 'Tap anywhere on the screen to make your bird flap!',
  },
  {
    id: 2,
    emoji: '⭐',
    birdColor: '#3498DB',
    title: 'COLLECT & UPGRADE',
    desc: 'Collect coins, unlock new birds and upgrade their powers!',
  },
];

export default function OnboardingScreen({ onDone }: Props) {
  const [current, setCurrent] = useState(0);
  const slideAnim = useRef(new Animated.Value(0)).current;
  const birdFloat = useRef(new Animated.Value(0)).current;

  React.useEffect(() => {
    Animated.loop(
      Animated.sequence([
        Animated.timing(birdFloat, { toValue: -12, duration: 900, useNativeDriver: true }),
        Animated.timing(birdFloat, { toValue: 0, duration: 900, useNativeDriver: true }),
      ])
    ).start();
  }, []);

  const goNext = () => {
    if (current < SLIDES.length - 1) {
      Animated.timing(slideAnim, {
        toValue: -(current + 1) * width,
        duration: 300,
        useNativeDriver: true,
      }).start(() => setCurrent(current + 1));
    } else {
      onDone();
    }
  };

  const slide = SLIDES[current];

  return (
    <View style={styles.container}>
      {/* Skip */}
      <TouchableOpacity style={styles.skip} onPress={onDone}>
        <Text style={styles.skipText}>SKIP</Text>
      </TouchableOpacity>

      {/* Bird display */}
      <Animated.View
        style={[styles.birdArea, { transform: [{ translateY: birdFloat }] }]}
      >
        <View style={[styles.birdCircle, { backgroundColor: slide.birdColor }]}>
          <View style={styles.eyeWhite}>
            <View style={styles.eyePupil} />
          </View>
          <View style={styles.beak} />
          <Text style={styles.birdEmoji}>{slide.emoji}</Text>
        </View>
        <View style={styles.shadow} />
      </Animated.View>

      {/* Text content */}
      <View style={styles.textBox}>
        <Text style={styles.title}>{slide.title}</Text>
        <Text style={styles.desc}>{slide.desc}</Text>
      </View>

      {/* Dots */}
      <View style={styles.dots}>
        {SLIDES.map((s) => (
          <View
            key={s.id}
            style={[styles.dot, current === s.id && styles.dotActive]}
          />
        ))}
      </View>

      {/* Next button */}
      <TouchableOpacity style={styles.nextBtn} onPress={goNext} activeOpacity={0.85}>
        <LinearGradient colors={['#56C568', '#27AE60']} style={styles.nextGrad}>
          <Text style={styles.nextText}>
            {current === SLIDES.length - 1 ? 'GET STARTED' : '→'}
          </Text>
        </LinearGradient>
      </TouchableOpacity>
    </View>
  );
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
    backgroundColor: '#fff',
    alignItems: 'center',
    paddingTop: 60,
    paddingBottom: 50,
  },
  skip: {
    position: 'absolute',
    top: 55,
    right: 24,
    backgroundColor: '#f0f0f0',
    borderRadius: 20,
    paddingHorizontal: 16,
    paddingVertical: 6,
  },
  skipText: { fontSize: 13, fontWeight: '700', color: '#666' },
  birdArea: {
    marginTop: 60,
    alignItems: 'center',
  },
  birdCircle: {
    width: 180,
    height: 180,
    borderRadius: 90,
    justifyContent: 'center',
    alignItems: 'center',
    shadowColor: '#000',
    shadowOffset: { width: 0, height: 10 },
    shadowOpacity: 0.25,
    shadowRadius: 16,
    elevation: 14,
  },
  eyeWhite: {
    position: 'absolute',
    top: 44,
    right: 34,
    width: 50,
    height: 50,
    borderRadius: 25,
    backgroundColor: '#fff',
    justifyContent: 'center',
    alignItems: 'center',
  },
  eyePupil: {
    width: 28,
    height: 28,
    borderRadius: 14,
    backgroundColor: '#1a1a2e',
  },
  beak: {
    position: 'absolute',
    right: 18,
    top: 80,
    width: 36,
    height: 24,
    backgroundColor: '#FF9800',
    borderRadius: 8,
  },
  birdEmoji: {
    position: 'absolute',
    bottom: 20,
    left: 20,
    fontSize: 32,
  },
  shadow: {
    width: 100,
    height: 18,
    backgroundColor: 'rgba(0,0,0,0.1)',
    borderRadius: 50,
    marginTop: 12,
  },
  textBox: {
    marginTop: 50,
    paddingHorizontal: 40,
    alignItems: 'center',
    flex: 1,
  },
  title: {
    fontSize: 28,
    fontWeight: '900',
    color: '#1a237e',
    letterSpacing: 2,
    marginBottom: 16,
    textAlign: 'center',
  },
  desc: {
    fontSize: 16,
    color: '#546E7A',
    textAlign: 'center',
    lineHeight: 24,
  },
  dots: {
    flexDirection: 'row',
    gap: 8,
    marginBottom: 24,
  },
  dot: {
    width: 10, height: 10,
    borderRadius: 5,
    backgroundColor: '#ddd',
  },
  dotActive: {
    backgroundColor: '#4CAF50',
    width: 28,
  },
  nextBtn: {
    borderRadius: 50,
    overflow: 'hidden',
    shadowColor: '#27AE60',
    shadowOffset: { width: 0, height: 6 },
    shadowOpacity: 0.4,
    shadowRadius: 10,
    elevation: 10,
  },
  nextGrad: {
    width: 64,
    height: 64,
    borderRadius: 32,
    justifyContent: 'center',
    alignItems: 'center',
  },
  nextText: {
    fontSize: 22,
    fontWeight: '900',
    color: '#fff',
  },
});
EOF

# ---- GAME SCREEN (Placeholder for Phase 2) ----
cat > src/screens/GameScreen.tsx << 'EOF'
import React from 'react';
import { View, Text, TouchableOpacity, StyleSheet, Dimensions } from 'react-native';
import { LinearGradient } from 'expo-linear-gradient';

const { width, height } = Dimensions.get('window');

interface Props {
  onBack: () => void;
}

export default function GameScreen({ onBack }: Props) {
  return (
    <LinearGradient colors={['#87CEEB', '#B8E4F9']} style={styles.container}>
      <Text style={styles.comingSoon}>🐦</Text>
      <Text style={styles.title}>Game Screen</Text>
      <Text style={styles.sub}>Physics engine coming in Phase 2!</Text>
      <TouchableOpacity style={styles.backBtn} onPress={onBack}>
        <Text style={styles.backText}>← BACK</Text>
      </TouchableOpacity>
    </LinearGradient>
  );
}

const styles = StyleSheet.create({
  container: { flex: 1, justifyContent: 'center', alignItems: 'center' },
  comingSoon: { fontSize: 80 },
  title: { fontSize: 28, fontWeight: '900', color: '#fff', marginTop: 16 },
  sub: { fontSize: 14, color: 'rgba(255,255,255,0.8)', marginTop: 8 },
  backBtn: {
    marginTop: 32,
    backgroundColor: 'rgba(255,255,255,0.9)',
    paddingHorizontal: 24,
    paddingVertical: 12,
    borderRadius: 24,
  },
  backText: { fontWeight: '800', color: '#1a237e', fontSize: 16 },
});
EOF

# ---- NAVIGATION ----
cat > src/navigation/AppNavigator.tsx << 'EOF'
import React, { useState, useEffect } from 'react';
import AsyncStorage from '@react-native-async-storage/async-storage';
import OnboardingScreen from '../screens/OnboardingScreen';
import MainMenuScreen from '../screens/MainMenuScreen';
import GameScreen from '../screens/GameScreen';

type Screen = 'onboarding' | 'menu' | 'game' | 'skins' | 'collection' | 'shop';

export default function AppNavigator() {
  const [screen, setScreen] = useState<Screen>('onboarding');

  useEffect(() => {
    AsyncStorage.getItem('onboardingDone').then((val) => {
      if (val === 'true') setScreen('menu');
    });
  }, []);

  const handleOnboardingDone = async () => {
    await AsyncStorage.setItem('onboardingDone', 'true');
    setScreen('menu');
  };

  if (screen === 'onboarding') {
    return <OnboardingScreen onDone={handleOnboardingDone} />;
  }
  if (screen === 'game') {
    return <GameScreen onBack={() => setScreen('menu')} />;
  }
  return (
    <MainMenuScreen
      onPlay={() => setScreen('game')}
      onSkins={() => setScreen('skins')}
      onCollection={() => setScreen('collection')}
      onShop={() => setScreen('shop')}
    />
  );
}
EOF

# ---- APP.TSX (entry point) ----
cat > App.tsx << 'EOF'
import React, { useEffect } from 'react';
import { GestureHandlerRootView } from 'react-native-gesture-handler';
import AppNavigator from './src/navigation/AppNavigator';
import { useGameStore } from './src/store/gameStore';

export default function App() {
  const { loadSavedData } = useGameStore();

  useEffect(() => {
    loadSavedData();
  }, []);

  return (
    <GestureHandlerRootView style={{ flex: 1 }}>
      <AppNavigator />
    </GestureHandlerRootView>
  );
}
EOF

# ---- Install zustand for state management ----
echo ""
echo "📦 Installing Zustand state manager..."
npm install zustand

echo ""
echo "✅ =================================="
echo "   ALL FILES CREATED SUCCESSFULLY!"
echo "================================== ✅"
echo ""
echo "📱 To run on your phone:"
echo "   npx expo start"
echo "   Then scan QR with Expo Go app"
echo ""
echo "📁 Files created:"
echo "   src/screens/MainMenuScreen.tsx   (Screen 1 ✅)"
echo "   src/screens/OnboardingScreen.tsx (Screen 2 ✅)"
echo "   src/screens/GameScreen.tsx       (Placeholder)"
echo "   src/components/bird/FluffyBird.tsx"
echo "   src/components/ui/Pipe.tsx"
echo "   src/components/ui/HUD.tsx"
echo "   src/navigation/AppNavigator.tsx"
echo "   src/store/gameStore.ts"
echo "   src/constants/colors.ts"
echo "   src/constants/gameConfig.ts"
echo ""
echo "🎮 Happy coding! Phase 2 = Game physics!"
echo ""
EOF

chmod +x /home/claude/fluffy-bird-setup/setup-fluffy-bird.sh
echo "Script created successfully"