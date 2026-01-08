# Induction-Motor-Fault-Detection-Through-1D-CNN-Signal-Processing-And-Machine-Learning
Faulty Analysis of a Three-Phase Induction Motor using Simulink, fixed 1D-CNN signal processing, and a machine-learning classifier.

> MATLAB + Simulink project for extracting CNN-based features from a three-phase induction motor and using them for fault analysis / dashboards.

---

## 1. Project Overview

This repo contains a complete pipeline for:

- Simulating a three-phase induction motor in Simulink  
- Logging key signals:
  - Stator currents `Is_abc`
  - Rotor currents `Ir_abc`
  - Rotor speed (RPM)
  - Electrical angle `θ`
- Passing these signals through a fixed 1D-CNN filter bank (LP, BP1, BP2, HP)  
- Extracting compact CNN features over sliding windows  
- Feeding those features to a pre-trained ML model and visual dashboard

The focus is **signal processing with CNNs**, not training deep networks.

---

## 2. Repository Structure

- `ThreePhaseInductionMachine.slx` / `.slxc`  
  Simulink model of the three-phase induction motor (dq0 model + mechanical system).

- `setupFixedCnn.m`  
  Designs 4 FIR filters (LP, BP1, BP2, HP), builds:
  - `netScalar`  – 1-channel CNN for scalar signals (speed, θ)  
  - `netCurrents` – 3-channel CNN for 3-phase currents  
  Saves everything to `fixedCnnFilter.mat`.

- `cnnFeaturesFromSignal.m`  
  Applies a fixed 1D-CNN to **one signal** (single window) and returns a 1×4 feature vector.

- `cnnFeaturesOverWindows.m`  
  Runs the CNN over **sliding windows** of a signal (with overlap) and returns:
  - `F`       – [numWindows × 4] feature matrix  
  - `tCenters` – time stamp of each window center

- `extractFeaturesThisRun.m`  
  After a simulation, loads:
  - `Is_signal`, `Ir_signal`, `speed_signal`, `theta_signal`, `tout`  
  Applies CNNs to each, builds:
  - `T_global`          – one 1×4 feature row per signal  
  - `features_windows`  – sliding-window feature matrices  
  Saves to `features_lastRun.mat`.

- `showFilterOutputs_AllSignals.m`  
  Uses the FIR kernels from `fixedCnnFilter.mat` to plot, for each signal:
  - Original waveform  
  - LP, BP1, BP2, HP filtered outputs

- `Final_Auto_Pipeline.m`  
  Example automation script that ties together:
  - Simulink run (optional manual step)  
  - Feature extraction  
  - ML model loading (`Final_ML_Model.mat`)  
  - Result generation / classification (depending on model)

- `output_dashboad.m`  
  Script to visualise:
  - CNN features  
  - ML outputs / fault indicators (e.g., healthy vs fault)

- `fixedCnnFilter.mat`  
  Saved networks and FIR filters.

- `features_lastRun.mat`  
  Last run’s CNN features (`T_global`, `features_windows`).

- `Grand_Dataset.mat`  
  Aggregated dataset of many runs (features + labels) used to train the ML model.

- `Final_ML_Model.mat`  
  Trained machine-learning model for fault analysis.

---

## 3. Requirements

- MATLAB (R2024b or similar)
- Simulink
- Toolboxes:
  - Signal Processing Toolbox
  - Deep Learning Toolbox
  - Statistics and Machine Learning Toolbox

---

## 4. How to Run the Pipeline

### Step 1 – Simulate the motor in Simulink

1. Open **ThreePhaseInductionMachine.slx**.  
2. Set the stop time (e.g., 6 s).  
3. Make sure the **To Workspace** blocks are configured to create:
   - `Is_signal` (N×3)
   - `Ir_signal` (N×3)
   - `speed_signal` (N×1)
   - `theta_signal` (N×1)
   - `tout` (N×1, time vector)
4. Click **Run**.

You should now see motor waveforms in the scopes and those variables in the MATLAB workspace.

---

### Step 2 – Build the fixed 1D-CNN filter bank

In MATLAB Command Window:

    setupFixedCnn

This will:

- Estimate sampling frequency `Fs` from `tout`
- Design 4 FIR filters: LP, BP1, BP2, HP  
- Build:
  - `netScalar`   (1-channel CNN)
  - `netCurrents` (3-channel CNN)
- Choose a time window (e.g., 0.5 s) and convert it to `windowLength` samples
- Save everything to `fixedCnnFilter.mat`

You should see a message like:

- `Total time = ... s, N = ..., Fs ≈ ... Hz`  
- `Window length set to ... samples (...) s`  

---

### Step 3 – Extract CNN features for this run

    extractFeaturesThisRun

This script:

- Loads `netScalar`, `netCurrents`, `windowLength` from `fixedCnnFilter.mat` (if not already in workspace)
- Reads `Is_signal`, `Ir_signal`, `speed_signal`, `theta_signal`, `tout`
- Runs the 1D-CNNs on:
  - The **last** window of each signal → single 1×4 feature vector per signal
  - All sliding windows (with 50% overlap) → feature matrices

You get:

- `T_global` – table with rows:
  - `"Is_abc"`, `"Ir_abc"`, `"Speed"`, `"Theta"`  
  and columns `Feat1…Feat4`
- `features_windows` – struct with fields:
  - `.Is_abc.F`, `.Ir_abc.F`, `.Speed.F`, `.Theta.F`  (each [numWindows×4])  
  - corresponding `.tCenter` vectors
- `features_lastRun.mat` – saved to disk

---

### Step 4 – (Optional) Visualise filter outputs

To see how the FIR/CNN filters shape each signal in time:

    showFilterOutputs_AllSignals

For each of the four signals (Isₐ, Irₐ, speed, θ), you’ll get a figure with:

- Row 1: original signal  
- Row 2: LP output  
- Row 3: BP1 output  
- Row 4: BP2 output  
- Row 5: HP output  

These plots are excellent for PPT slides to explain the signal-processing part.

---

### Step 5 – (Optional) Run ML model and dashboard

If you have `Grand_Dataset.mat` and `Final_ML_Model.mat`:

- `Final_Auto_Pipeline.m` can be adapted to:
  - Load many feature files
  - Apply `Final_ML_Model` (e.g., classifier / regressor)
  - Save predictions / fault labels

- `output_dashboad.m` can be used to:
  - Plot CNN features over time
  - Show ML outputs (e.g., “Healthy”, “Broken rotor bar”, etc.)
  - Prepare figures for reports or presentations

---

## 5. Suggested Use in Presentations

For a PPT focused on **signal and systems**:

1. Show the **Simulink model** of the induction motor (outer and inner diagrams).  
2. Show **scope outputs**: stator currents, rotor currents, speed, and electrical angle.  
3. Show the **1D-CNN filter outputs** (LP/BP1/BP2/HP) for:
   - Stator current Isₐ
   - Rotor current Irₐ
   - Rotor speed
   - Electrical angle θ
4. Explain briefly:
   - 1D-CNN as a learnable filter bank
   - How 4 filters → 4 features per signal per window
5. Optionally, show:
   - Example feature table (`T_global`)
   - Example sliding-window features (`features_windows`) as trends
   - A dashboard / ML output plot from `output_dashboad.m`

This keeps the emphasis on **signal processing with CNN filters**, while still hinting at the ML-based fault analysis.

---

## 6. License

Academic / educational use only.  
Please cite this project in reports or presentations as:

> “Faulty Analysis of Three-Phase Induction Motor using Machine Learning and Signal Processing (MATLAB/Simulink project).”
