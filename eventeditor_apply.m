% EVENTEDITOR_APPLY - Apply a single edit to the events of a dataset. Called
%                     by POP_EVENTEDITOR and EVENTEDITOR_WINDOW.
%
% Usage:
%   >> EEG = eventeditor_apply(EEG, action, value);
%
% Inputs:
%   EEG     - continuous dataset with events sorted by latency
%   action  - ['rename'|'renameall'|'remove'|'removeall'|'add']
%   value   - parameter of the action (see help pop_eventeditor)

function EEG = eventeditor_apply(EEG, action, value)

switch lower(action)
  case 'rename'
    checkindex(EEG, value{1});
    EEG = settype(EEG, value{1}, value{2});
  case 'renameall'
    EEG = settype(EEG, findname(EEG, value{1}), value{2});
  case 'remove'
    checkindex(EEG, value);
    EEG.event(value) = [];
  case 'removeall'
    EEG.event(findname(EEG, value)) = [];
  case 'add'
    EEG = addevent(EEG, value{1}, value{2});
  otherwise
    error('pop_eventeditor: unknown action ''%s''', action);
end

% ---------------------------------
function checkindex(EEG, index)
if ~isscalar(index) || ~ismember(index, 1:length(EEG.event))
  error('pop_eventeditor: invalid event index (the dataset has %d events)', length(EEG.event));
end
[~, isbound] = eventeditor_names(EEG.event);
if isbound(index)
  error('pop_eventeditor: event %d is a boundary event and cannot be edited', index);
end

% ---------------------------------
function index = findname(EEG, name)
[names, isbound] = eventeditor_names(EEG.event);
index = find(strcmp(names, num2str(name)) & ~isbound);
if isempty(index)
  fprintf('pop_eventeditor: no event named "%s" to edit\n', num2str(name));
end

% ---------------------------------
function EEG = settype(EEG, index, name)
name = strtrim(num2str(name));
if isempty(name) || strncmpi(name, 'boundary', 8)
  error('pop_eventeditor: the event name cannot be empty or start with ''boundary''');
end
if isempty(index), return; end

% numeric event types remain numeric if the new name is a number, otherwise
% all of them are converted to strings (types must all have the same format)
newtype = name;
if all(cellfun(@isnumeric, { EEG.event.type }))
  numval = str2double(name);
  if isfinite(numval) && isreal(numval) && strcmp(num2str(numval), name)
    newtype = numval;
  else
    names = eventeditor_names(EEG.event);
    [EEG.event.type] = names{:};
  end
end
[EEG.event(index).type] = deal(newtype);

% ---------------------------------
function EEG = addevent(EEG, latency, name)
if latency < 1 || latency > EEG.pnts
  error('pop_eventeditor: event latency must be between 1 and %d data points', EEG.pnts);
end
oldevent = EEG.event;
if isempty(EEG.event)
  EEG.event = struct('type', [], 'latency', latency);
else
  EEG.event(end+1).latency = latency;
end
if isfield(EEG.event, 'duration'), EEG.event(end).duration = 0; end
EEG = settype(EEG, length(EEG.event), name);

% add to the table of original events as well (as POP_EDITEVENTVALS does)
if isfield(EEG.event, 'urevent') && ~isempty(EEG.urevent)
  EEG.urevent(end+1).latency = eeg_urlatency(oldevent, latency);
  EEG.urevent(end).type      = EEG.event(end).type;
  if isfield(EEG.urevent, 'duration'), EEG.urevent(end).duration = 0; end
  EEG.event(end).urevent = length(EEG.urevent);
end

[~, order] = sort([ EEG.event.latency ]);
EEG.event  = EEG.event(order);
