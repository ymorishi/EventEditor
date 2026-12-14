% EVENTEDITOR_WINDOW - Scrolling data window to edit events. The window is
%                      created by EEGPLOT, to which buttons are added. Called
%                      by POP_EVENTEDITOR.
%
% Usage:
%   >> eventeditor_window(EEG);              % open the window
%   >> eventeditor_window(action, fig);      % callbacks of the window
%   >> eventeditor_window('click', fig, latency); % simulate a click at a
%                                            % given latency (in data points)
%
% Actions:
%   'edit'   - "Edit event" button: start or cancel selecting an event
%   'add'    - "Add new event" button: start or cancel selecting a latency
%   'list'   - "Choose from list..." button
%   'click'  - mouse click on the data
%   'save'   - "Save updated events" button
%   'close'  - window is being closed
%
% The state of the window is stored in the 'eventeditor' application data:
%   EEG0     - dataset when the window was opened
%   EEG      - dataset with the edits made so far
%   edits    - cell array of edits, as 'key', value inputs to POP_EVENTEDITOR
%   mode     - current mode: '' (none), 'edit' or 'add'
%   busy     - true when a dialog box is open
%   lastname - name of the last event added
%   allnames - all event names used so far, in the order of their colors

function eventeditor_window(action, fig, latency)

if isstruct(action)
  openwindow(action);
  return;
end

state = getappdata(fig, 'eventeditor');
if strcmp(action, 'close')
  closewindow(fig, state);
  return;
end
if state.busy, return; end % a dialog box is already open

switch action
  case { 'edit' 'add' }
    if strcmp(state.mode, action)
      setmode(fig, '');
    else
      setmode(fig, action);
    end
  case 'list'
    % preselect the event closest to the middle of the window
    g = get(fig, 'userdata');
    editevent(fig, nearestevent(state.EEG, (g.time+g.winlength/2)*g.srate));
  case 'click'
    if isempty(state.mode), return; end
    g = get(fig, 'userdata');
    if nargin < 3
      % the background axis starts at sample "lowlim" (see EEGPLOT)
      pos = get(findobj(fig, 'tag', 'backeeg'), 'currentpoint');
      if pos(1) < 0 || pos(1) > g.winlength*g.srate || pos(1,2) < 0 || pos(1,2) > 1, return; end
      latency = pos(1) + round(g.time*g.srate+1);
    end
    latency = min(max(round(latency), 1), state.EEG.pnts);
    if strcmp(state.mode, 'add')
      addevent(fig, latency);
    else
      [index, distance] = nearestevent(state.EEG, latency);
      if distance > 0.02*g.winlength*g.srate
        sethint(fig, 'Click closer to a marker, or');
      else
        editevent(fig, index);
      end
    end
  case 'save'
    saveevents(fig, state);
end

% ------------------------------------------------------------------
% open window: call eegplot then add controls
% ------------------------------------------------------------------
function openwindow(EEG)

options = { 'srate', EEG.srate, 'limits', [EEG.xmin EEG.xmax]*1000, ...
  'title', [ 'Edit events -- pop_eventeditor() -- ' EEG.setname ], ...
  'position', [50 50 1000 600], ...
  'selectcommand', { 'eventeditor_window(''click'', gcbf);' '' '' } };
if ~isempty(EEG.chanlocs)
  options = { options{:} 'eloc_file', EEG.chanlocs };
end

% eegplot only creates its event controls when there are events, so give it one
% (outside of the data). It is replaced by the actual events in refreshevents()
tmpevent = struct('type', 'none', 'latency', -10);
if isfield(EEG.event, 'duration'), tmpevent.duration = 0; end
eegplot(EEG.data, options{:}, 'events', tmpevent);
fig = gcf;

% clicking on the data opens dialog boxes, so make sure that the click callback
% can be interrupted by their buttons (EEGPLOT turns this off)
set(fig, 'interruptible', 'on', 'closerequestfcn', 'eventeditor_window(''close'', gcbf);');

% remove the menus used for rejecting data, and make closing from the menu ask
% for confirmation when there are unsaved edits
delete(findall(fig, 'type', 'uimenu', 'tag', 'displaywin'));
delete(findall(fig, 'type', 'uimenu', 'label', 'Accept and close'));
set(findall(fig, 'type', 'uimenu', 'label', 'Cancel and close'), 'label', 'Close', 'callback', 'close(gcbf);');
set(findall(fig, 'type', 'uimenu', 'label', 'Help'), 'callback', 'pophelp(''pop_eventeditor'');');

icadefs; % for GUIBUTTONCOLOR and BACKCOLOR
options = { 'parent', fig, 'style', 'pushbutton', 'units', 'normalized', 'backgroundcolor', GUIBUTTONCOLOR };
uicontrol(options{:}, 'position', [0.79 0.065 0.1 0.045], 'tag', 'evt_edit', ...
  'string', 'Edit event', 'callback', 'eventeditor_window(''edit'', gcbf);');
uicontrol(options{:}, 'position', [0.893 0.065 0.1 0.045], 'tag', 'evt_add', ...
  'string', 'Add new event', 'callback', 'eventeditor_window(''add'', gcbf);');
uicontrol(options{:}, 'position', [0.79 0.015 0.203 0.045], 'tag', 'evt_save', ...
  'string', 'Save updated events', 'callback', 'eventeditor_window(''save'', gcbf);');
uicontrol(options{:}, 'position', [0.2 0.075 0.12 0.035], 'tag', 'evt_list', 'visible', 'off', ...
  'string', 'Choose from list...', 'callback', 'eventeditor_window(''list'', gcbf);');
uicontrol('parent', fig, 'style', 'text', 'units', 'normalized', 'backgroundcolor', BACKCOLOR, ...
  'position', [0.01 0.073 0.185 0.03], 'tag', 'evt_hint', 'horizontalalignment', 'right', 'string', '');

setappdata(fig, 'eventeditor', struct('EEG0', EEG, 'EEG', EEG, 'edits', {{}}, ...
  'mode', '', 'busy', false, 'lastname', '', 'allnames', {{}}));
refreshevents(fig);

% ------------------------------------------------------------------
% close window, asking for confirmation if there are unsaved edits
% ------------------------------------------------------------------
function closewindow(fig, state)

if ~isempty(state) && ~isempty(state.edits)
  if state.busy, return; end
  setbusy(fig, true);
  res = questdlg2([ 'The edited events have not been saved.' 10 'Close the window and discard the edits?' ], ...
    'Edit events', 'Cancel', 'Discard edits', 'Cancel');
  if ~strcmp(res, 'Discard edits')
    if ishandle(fig), setbusy(fig, false); end
    return;
  end
end
delete(fig);

% ------------------------------------------------------------------
% dialog box to add an event
% ------------------------------------------------------------------
function addevent(fig, latency)

% show where the event will be added
g   = get(fig, 'userdata');
ax  = findobj(fig, 'tag', 'backeeg');
pos = latency - round(g.time*g.srate+1);
h   = plot(ax, [pos pos], ylim(ax), 'color', [0.5 0.5 0.5], 'linestyle', '--', 'linewidth', 2);

state    = getappdata(fig, 'eventeditor');
lastname = state.lastname;
if any(strcmpi(lastname, { 'default' 'factory' 'remove' }))
  lastname = [ '\' lastname ]; % reserved words for graphic object properties
end
uilist = { { 'style' 'text' 'string' sprintf('Latency: %s s', latstr(state.EEG, latency)) } ...
           { 'style' 'text' 'string' 'Event name:' } ...
           { 'style' 'edit' 'string' lastname 'tag' 'name' } };
setbusy(fig, true);
[~, ~, ~, res] = inputgui('geometry', { 1 [1 1.5] }, 'uilist', uilist, ...
  'title', 'Add new event', 'helpcom', 'pophelp(''pop_eventeditor'');');
if ~ishandle(fig), return; end
setbusy(fig, false);
if ishandle(h), delete(h); end
if isempty(res), return; end % cancel: another latency may be selected

name = strtrim(res.name);
if applyedit(fig, 'add', { latency name }, sprintf('Added "%s"', name))
  state = getappdata(fig, 'eventeditor');
  state.lastname = name;
  setappdata(fig, 'eventeditor', state);
end

% ------------------------------------------------------------------
% dialog box to rename or remove events
% ------------------------------------------------------------------
function editevent(fig, index)

state = getappdata(fig, 'eventeditor');
[names, isbound] = eventeditor_names(state.EEG.event);
editable = find(~isbound); % event index for each row of the list
names    = names(editable);
[allnames, ~, nameind] = unique(names);

liststr = cell(1, length(editable));
for ind = 1:length(editable)
  liststr{ind} = sprintf('%s s   %s', latstr(state.EEG, state.EEG.event(editable(ind)).latency), names{ind});
end
for ind = 1:length(allnames)
  popupstr{ind} = sprintf('%s (%d events)', allnames{ind}, sum(nameind == ind));
end
row = find(editable == index);

% radio buttons are exclusive, selecting an event also selects its name in the
% list of names, and typing a name selects renaming
setval  = @(tag, val) sprintf('set(findobj(gcbf, ''tag'', ''%s''), ''value'', %d);', tag, val);
cbone   = [ setval('one', 1) setval('all', 0) ];
cball   = [ setval('one', 0) setval('all', 1) ];
cbren   = [ setval('dorename', 1) setval('doremove', 0) ];
cbrem   = [ setval('dorename', 0) setval('doremove', 1) ];
cblist  = [ 'tmpnames = get(gcbf, ''userdata'');' ...
            'set(findobj(gcbf, ''tag'', ''allname''), ''value'', tmpnames(get(gcbo, ''value'')));' ...
            'clear tmpnames;' cbone ];

% the column width does not account for the radio buttons, hence the extra spaces
uilist = { { 'style' 'text' 'string' 'Events to edit' 'fontweight' 'bold' } ...
           { 'style' 'radiobutton' 'string' 'This event only:' 'value' 1 'tag' 'one' 'callback' cbone } ...
           { 'style' 'listbox' 'string' liststr 'value' row 'tag' 'event' 'callback' cblist } ...
           { 'style' 'radiobutton' 'string' 'All events named:        ' 'value' 0 'tag' 'all' 'callback' cball } ...
           { 'style' 'popupmenu' 'string' popupstr 'value' nameind(row) 'tag' 'allname' 'callback' cball } ...
           { } ...
           { 'style' 'text' 'string' 'Action' 'fontweight' 'bold' } ...
           { 'style' 'radiobutton' 'string' 'Rename to:' 'value' 1 'tag' 'dorename' 'callback' cbren } ...
           { 'style' 'edit' 'string' '' 'tag' 'newname' 'callback' cbren } ...
           { 'style' 'radiobutton' 'string' 'Remove' 'value' 0 'tag' 'doremove' 'callback' cbrem } };
setbusy(fig, true);
[~, ~, ~, res] = inputgui('geometry', { 1 [1 1.1] [1 1.1] 1 1 [1 1.1] 1 }, ...
  'geomvert', [1 6 1 0.5 1 1 1], 'uilist', uilist, 'userdata', nameind, ...
  'title', 'Edit event', 'helpcom', 'pophelp(''pop_eventeditor'');');
if ~ishandle(fig), return; end
setbusy(fig, false);
if isempty(res), return; end % cancel: another event may be selected

newname = strtrim(res.newname);
if res.one
  index   = editable(res.event);
  oldname = names{res.event};
  if res.doremove
    applyedit(fig, 'remove', index, sprintf('Removed "%s"', oldname));
  elseif ~strcmp(oldname, newname)
    applyedit(fig, 'rename', { index newname }, sprintf('Renamed "%s"', oldname));
  end
else
  oldname = allnames{res.allname};
  nevents = sum(nameind == res.allname);
  if res.doremove
    applyedit(fig, 'removeall', oldname, sprintf('Removed %d events', nevents));
  elseif ~strcmp(oldname, newname)
    applyedit(fig, 'renameall', { oldname newname }, sprintf('Renamed %d events', nevents));
  end
end

% ------------------------------------------------------------------
% apply edit, store it and update the display
% ------------------------------------------------------------------
function success = applyedit(fig, action, value, message)

state   = getappdata(fig, 'eventeditor');
success = false;
try
  state.EEG = eventeditor_apply(state.EEG, action, value);
catch err
  errordlg2(err.message, 'Edit events');
  return;
end
success     = true;
state.edits = { state.edits{:} action value };
setappdata(fig, 'eventeditor', state);
refreshevents(fig);
setmode(fig, '');
sethint(fig, message);

% ------------------------------------------------------------------
% save edited dataset and add it to EEGLAB as a new dataset
% ------------------------------------------------------------------
function saveevents(fig, state)

if isempty(state.edits)
  warndlg2('There are no edited events to save.', 'Edit events');
  return;
end
setmode(fig, '');
setbusy(fig, true);
try
  [EEG, com] = pop_eventeditor(state.EEG0, state.edits{:});
  EEG = eeg_hist(EEG, com);
  EEG.setname = strtrim([ EEG.setname ' edited events' ]);
  comname = [ 'EEG.setname = ''' strrep(EEG.setname, '''', '''''') ''';' ];
  EEG = eeg_hist(EEG, comname);
  [EEG, comsave] = pop_saveset(EEG); % ask for file name, empty output if cancelled
catch err
  if ishandle(fig), setbusy(fig, false); end
  errordlg2([ 'The dataset could not be saved: ' err.message ], 'Edit events');
  return;
end
if ~ishandle(fig), return; end
setbusy(fig, false);
if isempty(comsave), return; end
delete(fig);

if isempty(findobj('tag', 'EEGLAB'))
  fprintf('Edited dataset saved in %s\n', fullfile(EEG.filepath, EEG.filename));
  return;
end
eegh(com);
eegh(comname);
eegh(comsave);
assignin('base', 'EEGTMP', EEG);
evalin('base', [ '[ALLEEG, EEG, CURRENTSET, LASTCOM] = pop_newset(ALLEEG, EEGTMP, CURRENTSET, ''study'', ~isempty(STUDY)+0);' ...
                 'eegh(LASTCOM); clear EEGTMP; eeglab(''redraw'');' ]);

% ------------------------------------------------------------------
% update events in the eegplot window (same display as in EEGPLOT)
% ------------------------------------------------------------------
function refreshevents(fig)

state = getappdata(fig, 'eventeditor');
g     = get(fig, 'userdata');
[names, isbound] = eventeditor_names(state.EEG.event);

% EEGPLOT assigns colors to event names in alphabetical order. Here, new names
% are added at the end so that the color of a name does not change when editing
state.allnames  = [ state.allnames setdiff(names, state.allnames) ];
setappdata(fig, 'eventeditor', state);
[~, typeind]    = ismember(names, state.allnames);
[~, firstind]   = unique(typeind);

colors = { 'r', [0 0.8 0], 'm', 'c', 'k', 'b', [0 0.8 0] };
styles = { '-' '-' '-'  '-'  '-' '-' '-' '--' '--' '--'  '--' '--' '--' '--'};
g.eventcolors     = colors(mod(typeind-1, length(colors))+1);
g.eventstyle      = styles(mod(typeind-1, length(styles))+1);
g.eventwidths     = 1 + 1.5*isbound; % thick lines for boundary events
g.eventtypes      = names(firstind);
g.eventtypecolors = g.eventcolors(firstind);
g.eventtypestyle  = g.eventstyle(firstind);
g.eventtypewidths = g.eventwidths(firstind);

g.events          = state.EEG.event;
g.eventlatencies  = [];
g.eventlatencyend = [];
if ~isempty(g.events)
  g.eventlatencies = [ g.events.latency ]+1;
  if isfield(g.events, 'duration')
    g.eventlatencyend = g.eventlatencies + [ g.events.duration ]+1;
  end
end
g.plotevent = 'on';
set(fig, 'userdata', g);
figure(fig);
eegplot('drawb');

% ------------------------------------------------------------------
% start ('edit' or 'add') or stop ('') selecting a position on the data
% ------------------------------------------------------------------
function setmode(fig, mode)

state = getappdata(fig, 'eventeditor');
if strcmp(mode, 'edit')
  [~, isbound] = eventeditor_names(state.EEG.event);
  if all(isbound)
    warndlg2('This dataset has no events to edit.', 'Edit events');
    mode = '';
  end
end
state.mode = mode;
setappdata(fig, 'eventeditor', state);

labels = { 'Edit event' 'Add new event' };
hint   = '';
if strcmp(mode, 'edit')
  labels{1} = 'Cancel edit';
  hint      = 'Click an event marker, or';
elseif strcmp(mode, 'add')
  labels{2} = 'Cancel add';
  hint      = 'Click where to add the event';
end
set(findobj(fig, 'tag', 'evt_edit'), 'string', labels{1});
set(findobj(fig, 'tag', 'evt_add') , 'string', labels{2});
set(findobj(fig, 'tag', 'evt_list'), 'visible', fastif(strcmp(mode, 'edit'), 'on', 'off'));
set(fig, 'pointer', fastif(isempty(mode), 'arrow', 'crosshair'));
sethint(fig, hint);

if ~isempty(mode)
  % zooming takes over mouse clicks, and events may be hidden
  g = get(fig, 'userdata');
  zoom(fig, 'off');
  set(fig, 'windowbuttondownfcn', g.commandselect{1});
  refreshevents(fig);
end

% ------------------------------------------------------------------
function sethint(fig, str)
set(findobj(fig, 'tag', 'evt_hint'), 'string', str);

% ------------------------------------------------------------------
function setbusy(fig, busy)
state = getappdata(fig, 'eventeditor');
state.busy = busy;
setappdata(fig, 'eventeditor', state);

% ------------------------------------------------------------------
% index of the closest event that can be edited
% ------------------------------------------------------------------
function [index, distance] = nearestevent(EEG, latency)
[~, isbound] = eventeditor_names(EEG.event);
distances = abs([ EEG.event.latency ] - latency);
distances(isbound) = Inf;
[distance, index] = min(distances);

% ------------------------------------------------------------------
% event latency in seconds, as displayed on the time axis of EEGPLOT
% ------------------------------------------------------------------
function str = latstr(EEG, latency)
str = sprintf('%.3f', (latency-1)/EEG.srate);
