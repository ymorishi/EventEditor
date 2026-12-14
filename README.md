# EventEditor

EEGLAB plugin to rename, remove and add events (markers) of a **continuous**
dataset in a scrolling window based on `eegplot`.

## Installation

Copy the folder `EventEditor1.0` into the `plugins` folder of EEGLAB and restart
EEGLAB. EEGLAB itself is not modified.

## Use

Load a dataset and select **Plot > Edit events (scroll)**. The window is the
usual `eegplot` window (without the tools to mark and reject data), with:

| Button | Function |
|--------|----------|
| **Edit event** | Click on an event marker, or press *Choose from list...*. Rename or remove this event only, or all events with the same name. |
| **Add new event** | Click on the data where the event should be added, then enter its name. |
| **Save updated events** | Choose a file name. The edited dataset is saved and added to EEGLAB as a new dataset, and the window closes. The original dataset is not changed. |

Press *Edit event* or *Add new event* again to cancel. Closing the window without
saving discards the edits, after a warning. To place or select an event more
precisely, shorten the time range (*Settings > Time range to display*).

## Scripts

Edits made in the window are stored in the dataset history as one command, which
can be used in scripts:

```matlab
EEG = pop_eventeditor(EEG, 'renameall', {'square' 'target'}, ...  % all events with this name
                           'rename',    {12 'target_late'}, ...   % event number 12
                           'removeall', 'rt', ...
                           'remove',    3, ...
                           'add',       {1234 'artifact'});       % latency in data points
```

See `help pop_eventeditor`.

## Notes

- Boundary events mark data discontinuities and cannot be edited.
- `EEG.urevent` keeps the original names of renamed events, and removed events.
