# EventEditor

**Click-to-edit events in the EEGLAB scroll view.**

EventEditor is an [EEGLAB](https://eeglab.org) plugin to rename, remove and add
events (markers) of a **continuous** dataset in a scrolling window based on
`eegplot`. Every edit can also be scripted from the MATLAB command line.

## Requirements

- MATLAB
- EEGLAB (developed with version 2026.1.0)

## Installation

The plugin goes into the `plugins` folder of EEGLAB, in a folder named
`EventEditor1.0`. EEGLAB itself is not modified.

**With git**, from the `plugins` folder:

```
git clone https://github.com/ymorishi/EventEditor.git EventEditor1.0
```

**Without git**, choose *Code > Download ZIP* on the GitHub page, unzip it into the
`plugins` folder, and rename the folder `EventEditor-main` to `EventEditor1.0`.

Then restart EEGLAB.

## Use

Load a continuous dataset and select **Plot > Edit events (scroll)**. The window is
the usual `eegplot` window (without the tools to mark and reject data), with:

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

Edits are applied in the order in which they are given, so event numbers take the
previous edits of the same call into account. See `help pop_eventeditor`.

## Notes

- Only single, continuous datasets are supported, not epoched data or a STUDY.
- Boundary events mark data discontinuities and cannot be edited.
- `EEG.urevent` keeps the original names of renamed events, and removed events.

## License

EventEditor is released under the [MIT License](LICENSE). It is free to use, modify
and share, and is provided "as is", without warranty of any kind.

Copyright (c) 2026 Yosuke Morishima
