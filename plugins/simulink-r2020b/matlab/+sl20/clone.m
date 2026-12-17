function [m,path]=clone(src,file)
assert(strcmp(get_param(src,'BlockDiagramType'),'model')&&strcmp(get_param(src,'SimulationStatus'),'stopped'),'Expected stopped model.');
assert(strcmp(get_param(src,'Dirty'),'off'),'Unsaved source. Save your intended baseline first.');
original=get_param(src,'FileName');assert(isfile(original),'Missing source file.');
[~,~,ext]=fileparts(original);[d,m,e]=fileparts(file);
assert(strcmpi(e,ext)&&strcmpi(e,'.slx')&&isvarname(m)&&~bdIsLoaded(m)&&~isfile(file)&&isfolder(d),'Choose a fresh .slx path with a unique model name.');
assert(isempty(which([m '.slx']))&&isempty(which([m '.mdl'])),'Name shadows another model.');
path=fullfile(d,[m e]);[ok,msg]=copyfile(original,path);assert(ok,msg);
try
 load_system(path);
 assert(strcmpi(char(java.io.File(get_param(m,'FileName')).getCanonicalPath),char(java.io.File(path).getCanonicalPath)),'Wrong copy loaded.');
catch ex
 if bdIsLoaded(m),close_system(m,0);end
 if isfile(path),delete(path);end
 rethrow(ex);
end
end