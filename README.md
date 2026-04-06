# Whack-a-Mole Customizer (Godot 4)

A highly polished, customizable 2D Whack-a-Mole game built natively in Godot 4, featuring advanced hit detection, dynamic scaling, and an intuitive in-game character personalization system.

## 🚀 Features
- **Action-Packed Gameplay Mechanism**: Incremental speed upgrades, precise hit-box detection, auto-extending time caps based on accuracy, and a pre-game countdown!
- **Dynamic Character Replacement (`CTRL+R`)**: A fully native GDScript-powered CanvasLayer UI allowing you to hot-swap all 10 mole variants in memory during runtime!
- **Automatic Scaling Framework**: Just supply any `.png` and the engine automatically pads, scales, and drops your custom character perfectly to the bottom-depth of the dirt hole.
- **Visual Dizzy Effects Engine**: Don't have a dizzy graphic? No problem! Toggle the "Auto-Dizzy" feature and Godot will automatically duplicate your character, construct an overlapping dizzy ghost-effect mathematically, and orbit animated stars/X-eyes dynamically over its head!

## 🎮 How to Play
1. **Launch the Game**: You will be met with a slick 3-second countdown timer.
2. **Whack!**: Click the left mouse button to swing the hammer precisely over the moles as they pop out of the 9 holes.
3. **Pacing**: Every consecutive hit rewards you +10 score, caps your time +1.0s, and slightly increases the animation popup speed! Reach the High score!

## 🖌️ How to Customize Characters
You can easily personalize all of the mole characters seamlessly without opening any config files!

1. Load the game entirely.
2. At any point, press `CTRL+R` on your keyboard to pause the game and open the **Customization Grid UI**.
3. You will see 10 unique character slots visually tracking what the active memory state is for each mole.
4. Click any thumbnail to open your local File Dialogue and select a custom `.png`.
5. Checking **Auto-Dizzy** will allow the engine to forge the visual effect for you. Unchecking it allows you to optionally provide your own AI-generated dizzy state picture!
6. Click **APPLY ALL CHANGES** at the bottom — the game will process your graphics, load them natively into memory, and execute a flawless `restart_game()` loop instantly!

## 🛠️ Built With
- **Godot Engine 4.x**
- GDScript (UI overlays, Tween animations, SubViewport rendering)
