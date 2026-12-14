% EVENTEDITOR_NAMES - Get event types as strings, and find boundary events.
%
% Usage:
%   >> [names, isbound] = eventeditor_names(event);
%
% Inputs:
%   event    - EEG.event structure
%
% Outputs:
%   names    - [cell] event types, numeric types being converted to strings
%   isbound  - [logical] true for boundary events

function [names, isbound] = eventeditor_names(event)

names   = {};
isbound = false(1, 0);
if isempty(event), return; end

names   = cellfun(@num2str, { event.type }, 'uniformoutput', false);
isbound = false(1, length(event));
isbound(eeg_findboundaries(event)) = true;
