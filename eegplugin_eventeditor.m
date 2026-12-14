% EEGPLUGIN_EVENTEDITOR - EEGLAB plugin to edit events (markers) in the
%                         scrolling data display. Adds the menu item
%                         "Plot > Edit events (scroll)".
%
% Usage:
%   >> eegplugin_eventeditor(fig, trystrs, catchstrs);
%
% Inputs:
%   fig        - [integer] EEGLAB main figure
%   trystrs    - [struct] "try" strings for menu callbacks
%   catchstrs  - [struct] "catch" strings for menu callbacks
%
% See also: POP_EVENTEDITOR, EEGPLOT

function vers = eegplugin_eventeditor(fig, trystrs, catchstrs)

vers = 'EventEditor1.0';
if nargin < 3
  error('eegplugin_eventeditor requires 3 arguments');
end

% continuous data only: the item is disabled at startup, for epoched data and
% for a STUDY (check_cont also catches epoched data)
cmd = [ trystrs.check_cont '[~, LASTCOM] = pop_eventeditor(EEG);' catchstrs.add_to_hist ];
plotmenu = findobj(fig, 'tag', 'plot');
uimenu(plotmenu, 'label', 'Edit events (scroll)', 'separator', 'on', ...
  'userdata', 'startup:off;epoch:off', 'callback', cmd);
