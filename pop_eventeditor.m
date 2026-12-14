% POP_EVENTEDITOR - Rename, remove and add events of a continuous dataset,
%                   either in a scrolling window similar to EEGPLOT or from
%                   the command line.
%
% Usage:
%   >> pop_eventeditor(EEG);                           % open the window
%   >> EEG = pop_eventeditor(EEG, 'key', value, ...);  % command line
%
% Graphic interface:
%   "Edit event"     - [button] then click on an event marker, or press
%                      "Choose from list...". The event, or all events with
%                      the same name, can be renamed or removed.
%   "Add new event"  - [button] then click on the data where the event must be
%                      added, and enter its name.
%   "Save updated events" - [button] save the edited dataset under a new file
%                      name and add it to EEGLAB as a new dataset. The
%                      original dataset is not modified.
%   Pressing "Edit event" or "Add new event" a second time cancels it. All
%   other controls are those of EEGPLOT.
%
% Optional inputs (edits are applied in the order in which they are given):
%   'rename'     - { index 'newname' } rename event number index in EEG.event
%   'renameall'  - { 'oldname' 'newname' } rename all events named 'oldname'
%   'remove'     - [integer] remove event number index in EEG.event
%   'removeall'  - ['name'] remove all events with this name
%   'add'        - { latency 'name' } add an event. The latency is in data
%                  points, as in EEG.event.latency.
%
% Outputs:
%   EEG  - dataset with the edited events. When the window is opened, this is
%          the input dataset: the edited dataset is only created when pressing
%          "Save updated events".
%   com  - command for the EEGLAB history
%
% Example:
%   EEG = pop_eventeditor(EEG, 'renameall', {'square' 'target'}, 'remove', 12);
%
% Notes: Event indices follow EEG.event sorted by latency, and take previous
%        edits of the same call into account. Boundary events mark data
%        discontinuities and cannot be edited. EEG.urevent keeps the original
%        names of renamed events and a copy of removed events.
%
% See also: EEGPLUGIN_EVENTEDITOR, EVENTEDITOR_WINDOW, EEGPLOT,
%           POP_EDITEVENTVALS

function [EEG, com] = pop_eventeditor(EEG, varargin)

com = '';
if nargin < 1
  help pop_eventeditor;
  return;
end
if length(EEG) ~= 1 || isempty(EEG.data) || EEG.trials > 1
  error('pop_eventeditor() only works on a single continuous dataset');
end

% sort and clean events first, so that event indices are the same in the window
% and when running the history command
EEG = eeg_checkset(EEG, 'eventconsistency');

if nargin < 2
  eventeditor_window(EEG);
  return;
end

comargs = '';
for ind = 1:2:length(varargin)
  EEG = eventeditor_apply(EEG, varargin{ind}, varargin{ind+1});
  comargs = [ comargs ', ' tostr(varargin{ind}) ', ' tostr(varargin{ind+1}) ];
end
EEG = eeg_checkset(EEG, 'eventconsistency');
EEG = eeg_checkset(EEG, 'checkur');
com = [ 'EEG = pop_eventeditor(EEG' comargs ');' ];

% convert parameter to string (vararg2str is not used because it doubles the
% characters % and \ which would change event names)
% --------------------------------------------------------------------------
function str = tostr(val)
if iscell(val)
  str = [ '{' tostr(val{1}) ' ' tostr(val{2}) '}' ];
elseif ischar(val)
  str = [ '''' strrep(val, '''', '''''') '''' ];
else
  str = sprintf('%.15g', val);
end
