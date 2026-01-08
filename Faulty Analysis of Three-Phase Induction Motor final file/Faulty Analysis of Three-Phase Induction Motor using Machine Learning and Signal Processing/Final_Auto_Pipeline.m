function Final_Auto_Pipeline()
    % COMPLETE AUTOMATED PIPELINE: SIMULINK -> CNN -> RF MODEL -> GUI
    % Updates: Fixed "Signal Short" crash, Added "Fault Selector" Dropdown
    
    % --- CONFIGURATION ---
    modelName = 'ThreePhaseInductionMachine'; 
    
    % --- LOAD RESOURCES ---
    if isfile('fixedCnnFilter.mat')
        load('fixedCnnFilter.mat', 'netCurrents', 'windowLength');
    else
        errordlg('Missing fixedCnnFilter.mat! Run setupFixedCnn.m first.'); return;
    end
    
    if isfile('Final_ML_Model.mat')
        % Try loading RF model, fallback to SVM if RF missing
        vars = load('Final_ML_Model.mat');
        if isfield(vars, 'rfModel')
            aiModel = vars.rfModel;
        elseif isfield(vars, 'svmModel')
            aiModel = vars.svmModel;
        else
            errordlg('No valid model found in Final_ML_Model.mat!'); return;
        end
    else
        errordlg('Missing Final_ML_Model.mat! Run training script first.'); return;
    end

    % --- UI SETUP (Dark Theme) ---
    fig = uifigure('Name', 'AI-Powered Fault Diagnosis System', ...
        'Position', [50, 50, 1400, 850], 'Color', [0.08 0.08 0.08]);
    
    mainLayout = uigridlayout(fig, [2, 1]);
    mainLayout.RowHeight = {100, '1x'}; % Taller header for controls
    mainLayout.Padding = [0 0 0 0];
    
    % Header
    header = uipanel(mainLayout);
    header.Layout.Row = 1;
    header.BackgroundColor = [0.05 0.05 0.05];
    header.BorderType = 'none';
    
    uilabel(header, 'Text', 'AUTOMATED FAULT DETECTION PIPELINE', ...
        'Position', [20, 50, 600, 30], 'FontSize', 24, 'FontWeight', 'bold', ...
        'FontColor', [0 1 1]); 

    lblStatus = uilabel(header, 'Text', 'SYSTEM READY', ...
        'Position', [900, 60, 300, 20], 'HorizontalAlignment', 'right', ...
        'FontWeight', 'bold', 'FontColor', [0.5 0.5 0.5]); 
    
    % --- NEW: FAULT SELECTOR DROPDOWN ---
    uilabel(header, 'Text', 'SELECT SCENARIO:', ...
        'Position', [20, 15, 150, 20], 'FontColor', 'white', 'FontWeight', 'bold');
    
    ddFault = uidropdown(header, ...
        'Position', [150, 15, 250, 25], ...
        'Items', {'Use Current Workspace Params', 'Force HEALTHY', 'Force ROTOR FAULT', 'Force BEARING FAULT', 'Force CORE FAULT', 'Force STATOR FAULT'}, ...
        'BackgroundColor', [0.2 0.2 0.2], 'FontColor', 'white');

    % Run Button
    btn = uibutton(header, 'push', ...
        'Text', 'RUN LIVE DIAGNOSIS', ...
        'Position', [1150, 30, 220, 45], ...
        'BackgroundColor', [0 0.6 0.4], 'FontColor', 'white', ...
        'FontSize', 14, 'FontWeight', 'bold', ...
        'ButtonPushedFcn', @(btn,event) run_automation(btn, modelName, fig, lblStatus, ddFault));

    % Content Grid
    contentGrid = uigridlayout(mainLayout, [1, 2]);
    contentGrid.Layout.Row = 2;
    contentGrid.ColumnWidth = {'2.5x', '1x'}; 
    contentGrid.Padding = [15 15 15 15];
    contentGrid.ColumnSpacing = 15;
    
    % Left: Live Signal Monitor
    pnlGraph = uipanel(contentGrid);
    pnlGraph.Layout.Column = 1;
    pnlGraph.BackgroundColor = [0.12 0.12 0.12];
    pnlGraph.Title = 'LIVE SENSOR DATA (Stator Current)';
    pnlGraph.TitlePosition = 'centertop';
    pnlGraph.FontSize = 14; pnlGraph.ForegroundColor = 'white';
    
    ax = uiaxes(pnlGraph);
    ax.Position = [50 50 850 550];
    ax.BackgroundColor = [0.05 0.05 0.05];
    ax.XColor = [0.7 0.7 0.7]; ax.YColor = [0.7 0.7 0.7];
    ax.GridColor = [0.3 0.3 0.3]; ax.GridAlpha = 0.5;
    grid(ax, 'on');

    % Right: AI Prediction Dashboard
    pnlResult = uipanel(contentGrid);
    pnlResult.Layout.Column = 2;
    pnlResult.BackgroundColor = [0.1 0.1 0.1];
    pnlResult.Title = 'AI DIAGNOSIS RESULT';
    pnlResult.TitlePosition = 'centertop';
    pnlResult.FontSize = 14; pnlResult.ForegroundColor = [0 1 1];
    
    lblPredTitle = uilabel(pnlResult, 'Text', 'DETECTED STATE:', ...
        'Position', [20, 550, 300, 30], 'FontSize', 16, 'FontColor', 'white', 'HorizontalAlignment', 'center');
    
    lblPrediction = uilabel(pnlResult, 'Text', 'WAITING...', ...
        'Position', [20, 480, 300, 60], 'FontSize', 28, 'FontWeight', 'bold', ...
        'FontColor', [0.5 0.5 0.5], 'HorizontalAlignment', 'center', ...
        'BackgroundColor', [0.05 0.05 0.05]);

    txtDetails = uitextarea(pnlResult, ...
        'Position', [20, 50, 300, 400], ...
        'Editable', 'off', 'BackgroundColor', [0.1 0.1 0.1], ...
        'FontColor', [0.9 0.9 0.9], 'FontSize', 12, 'FontName', 'Consolas', ...
        'Value', {'Select a scenario and press RUN...'});

    % --- AUTOMATION LOGIC ---
    function run_automation(btn, modelName, fig, lblStatus, ddFault)
        btn.Enable = 'off';
        lblStatus.Text = 'Step 1: Configuring Physics...'; 
        lblStatus.FontColor = 'yellow'; drawnow;
        
        try
            % 1. INJECT FAULTS (Based on Dropdown Selection)
            choice = ddFault.Value;
            % Defaults
            Rs=6; Rr=6; Lm=0.5; D=0.003; TL=10;
            
            switch choice
                case 'Force HEALTHY'
                    % Keep defaults
                case 'Force ROTOR FAULT'
                    Rr = 25; % High Resistance
                case 'Force BEARING FAULT'
                    D = 0.2; % High Friction
                case 'Force CORE FAULT'
                    Lm = 0.15; % Saturation
                case 'Force STATOR FAULT'
                    Rs = 25; % Loose connection
                case 'Use Current Workspace Params'
                    % Do nothing, use whatever is in workspace
                    try
                        Rs = evalin('base', 'var_Rs'); Rr = evalin('base', 'var_Rr');
                        Lm = evalin('base', 'var_Lm'); D = evalin('base', 'var_D');
                        TL = evalin('base', 'var_TL');
                    catch
                        % If vars don't exist, set defaults
                    end
            end
            
            % Push params to workspace
            assignin('base', 'var_Rs', Rs); assignin('base', 'var_Rr', Rr);
            assignin('base', 'var_Lm', Lm); assignin('base', 'var_D', D);
            assignin('base', 'var_TL', TL);
            
            % 2. RUN SIMULATION
            lblStatus.Text = 'Step 2: Simulating Digital Twin...'; drawnow;
            simOut = sim(modelName, 'StopTime', '0.4', 'ReturnWorkspaceOutputs', 'on');
            
            % 3. ROBUST DATA EXTRACTION
            if isfield(simOut, 'Is_abc'), raw = simOut.Is_abc;
            elseif isfield(simOut, 'simout'), raw = simOut.simout;
            else, raw = simOut.get('Is_abc'); end
            
            if isstruct(raw), sig = raw.signals.values; else, sig = raw.data; end
            
            % --- CRASH FIX: AUTO-PADDING ---
            % If signal is shorter than what CNN needs, we repeat the data to fill the window
            requiredLen = windowLength;
            currentLen = size(sig, 1);
            
            if currentLen < requiredLen
                paddingNeeded = requiredLen - currentLen;
                % Pad with zeros or repeat the last value
                padding = repmat(sig(end,:), paddingNeeded, 1); 
                sig_processed = [sig; padding]; 
                warning('Signal was short. Auto-padded %d samples.', paddingNeeded);
            else
                % Take the last window (steady state)
                sig_processed = sig(end-requiredLen+1:end, :);
            end

            % PLOT
            plot(ax, sig(:,1), 'Color', [0 1 0], 'LineWidth', 1.5);
            title(ax, ['Stator Current (' choice ')'], 'Color', 'white');
            xlim(ax, [0 size(sig,1)]); 
            
            % 4. AI PREDICTION
            lblStatus.Text = 'Step 3: AI Analysis...'; drawnow;
            
            % Extract Features
            features = cnnFeaturesFromSignal(sig_processed, netCurrents, windowLength);
            
            % Predict
            [predictedLabel, scores] = predict(aiModel, features);
            confidence = max(scores);
            
            % 5. UPDATE GUI
            res = char(predictedLabel);
            lblPrediction.Text = upper(res);
            
            if strcmp(res, 'Healthy')
                lblPrediction.FontColor = [0 1 0]; lblPrediction.BackgroundColor = [0 0.3 0];
            else
                lblPrediction.FontColor = [1 0.2 0.2]; lblPrediction.BackgroundColor = [0.3 0 0];
            end
            
            featStr = sprintf('CNN ENERGY FEATURES:\n1. Low Freq:   %.4f\n2. Fundamental: %.4f\n3. Harmonics:   %.4f\n4. High Freq:   %.4f\n', ...
                features(1), features(2), features(3), features(4));
            
            report = [featStr, sprintf('\n-----------------------\nAI CONFIDENCE: %.1f%%\n-----------------------\nScenario: %s', confidence*100, choice)];
            txtDetails.Value = {report};
            
            lblStatus.Text = 'SUCCESS'; lblStatus.FontColor = [0 1 0];
            
        catch ME
            lblStatus.Text = 'ERROR'; lblStatus.FontColor = 'red';
            uialert(fig, ME.message, 'Pipeline Error');
        end
        btn.Enable = 'on';
    end
end