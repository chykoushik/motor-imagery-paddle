# Motor Imagery Paddle Game

A lightweight EEG-based Brain-Computer Interface (BCI) game that uses motor imagery to control a paddle in real-time.

## Overview

This project implements a complete BCI pipeline for motor imagery (MI) hand movement classification:

1. **Offline Phase**: Feature extraction and model training from recorded CSV data
2. **Online Phase**: Real-time EEG streaming and classification for live game control
3. **Classification**: Nearest-centroid model for left/right hand imagery detection
4. **Game**: Interactive paddle game controlled by your thoughts

## Features

- Real-time EEG data streaming via Lab Streaming Layer (LSL)
- Mu (8-12 Hz) and beta (13-30 Hz) band power feature extraction
- Nearest-centroid classifier for motor imagery detection
- Live paddle control based on imagined hand movements
- 15-round gameplay with warm-up and scoring phases

## Requirements

### Hardware
- Unicorn EEG headset (8-channel) by g.tec

### Software
- MATLAB R2020b or later
- Signal Processing Toolbox
- Lab Streaming Layer (LSL) for MATLAB
- Unicorn LSL application (from g.tec)

## Installation

1. Clone this repository:
```bash
git clone https://github.com/yourusername/motor-imagery-paddle.git
cd motor-imagery-paddle
```

2. Install Lab Streaming Layer (LSL) for MATLAB
3. Install and configure the Unicorn LSL application

## Quick Start

### 1. Start LSL Stream
- Open the Unicorn LSL application
- Connect to your Unicorn EEG device
- Click 'Start' to begin streaming

### 2. Test Connection
Verify your setup in MATLAB:
```matlab
>> test_lsl_connection
```
You should see stream information and a plot of EEG data.

### 3. Launch the Game
Run the main game script:
```matlab
>> BCI_Paddle_Game_Live
```
The game will open after a 2-second pre-buffering period.

## How to Play

- **15 rounds total**: 5 warm-up rounds (not scored) + 10 scored rounds
- Each round displays a target direction (LEFT or RIGHT) and drops a ball
- Control the paddle using motor imagery:
  - **Imagine LEFT hand movement** → paddle moves LEFT
  - **Imagine RIGHT hand movement** → paddle moves RIGHT

### Tips for Best Performance
- Use **kinesthetic imagery** (feel the movement, don't visualize it)
- **Do NOT actually move** your hands
- Stay relaxed and avoid muscle tension
- Focus on the sensation of moving your hand

## System Architecture

### Offline Training Phase
1. Load recorded EEG data from CSV files
2. Segment data into trials based on trigger signals
3. Extract frequency-domain features (mu and beta band power from motor channels)
4. Train nearest-centroid classifier
5. Save model parameters (centroids and normalization statistics)

### Online Inference Phase
1. Stream EEG data in real-time using LSL
2. Buffer data into sliding windows
3. Extract features using the same pipeline
4. Normalize features using saved statistics
5. Classify using pretrained centroids
6. Output discrete control commands (left/right/none)
7. Update paddle position in game

## Project Structure
```
├── extract_features_window.m       # Feature extraction (mu/beta band power)
├── bandpower_from_psd.m           # Band power computation from PSD
├── extract_trials_from_csv.m      # Trial segmentation from CSV files
├── BCI_MI_cells_v01.mlx           # Training live script
├── model_pkg.mat                  # Pre-trained classifier package
├── test_lsl_connection.m          # LSL connection test
├── BCI_Paddle_Game_Live.m         # Main game script
├── init_live.m                    # LSL initialization
└── get_bci_step_live.m            # Real-time classification
```

### Key Files

- **`extract_features_window.m`**: Computes mu (8–12 Hz) and beta (13–30 Hz) band power from motor cortex channels using Welch PSD
- **`bandpower_from_psd.m`**: Computes band power from PSD using trapezoidal integration
- **`extract_trials_from_csv.m`**: Segments EEG trials and generates labeled training data
- **`BCI_MI_cells_v01.mlx`**: Complete training pipeline with model evaluation and export
- **`model_pkg.mat`**: Pre-trained classifier with normalization parameters
- **`BCI_Paddle_Game_Live.m`**: Real-time game with integrated EEG classification
- **`init_live.m`**: LSL stream resolution and inlet creation
- **`get_bci_step_live.m`**: Real-time feature extraction and classification

## Training Your Own Model

1. Record EEG data with labeled motor imagery trials
2. Save data in CSV format with trigger signals
3. Open `BCI_MI_cells_v01.mlx` in MATLAB
4. Update file paths to your recorded data
5. Run the live script to:
   - Extract trials
   - Compute features
   - Train classifier
   - Evaluate performance
   - Export model to `model_pkg.mat`

## Troubleshooting

**No LSL stream detected:**
- Ensure Unicorn LSL application is running
- Verify the headset is connected
- Check that streaming has been started

**Poor classification accuracy:**
- Ensure proper electrode placement
- Practice motor imagery techniques
- Record more training data
- Stay relaxed and avoid muscle artifacts

**Game not responding:**
- Run `test_lsl_connection.m` to verify data flow
- Check that `model_pkg.mat` exists and is loaded
- Ensure sufficient pre-buffering time (2 seconds)

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## License
This project is licensed under the MIT License - see the LICENSE file for details.

## Acknowledgments

- Developed using the g.tec Unicorn EEG system
- Built with Lab Streaming Layer (LSL) for real-time data streaming
- Implements motor imagery BCI paradigm for game control

## References

- Motor Imagery BCI techniques
- Mu and Beta rhythm suppression during motor imagery
- Nearest-centroid classification for BCI

---

**Note**: This is a research/educational project. EEG-based BCI systems require practice and proper setup for optimal performance.
