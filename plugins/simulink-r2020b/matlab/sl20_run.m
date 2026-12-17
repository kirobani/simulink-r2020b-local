function result=sl20_run(action,a)
% R2020b local tools. Input is a struct or a JSON object.
if nargin<2,a=struct;end
if ischar(a)||isstring(a),a=jsondecode(char(a));end
assert(isstruct(a)&&isscalar(a),'Expected a scalar options structure.');
switch action
 case 'session_info'
  result=struct('matlab',version,'release',version('-release'),'models',{find_system('SearchDepth',0,'Type','block_diagram','BlockDiagramType','model')});
 case 'model_open'
  file=char(a.file);assert(isfile(file),'Missing model file.');
  [~,m,e]=fileparts(file);assert(ismember(lower(e),{'.slx','.mdl'})&&isvarname(m),'Expected a Simulink file.');
  if bdIsLoaded(m),assert(samefile(file,get_param(m,'FileName')),'A different file with this model name is open.');end
  if isfield(a,'folders')
   d=cellstr(a.folders);for j=1:numel(d),assert(isfolder(d{j}),'Missing dependency folder.');end
   addpath(d{:},'-begin');
  end
  load_system(file);assert(samefile(file,get_param(m,'FileName')),'Unexpected model resolution.');
  result=sl20.inspect('model_overview',struct('model',m));
 case {'model_overview','model_read','model_query_params','model_check','model_find'}
  result=sl20.inspect(action,a);
 case 'model_edit'
  result=sl20.edit(a);
 case {'model_simulate','model_test'}
  result=sl20.simcheck(a,strcmp(action,'model_test'));
 case {'bus_read','bus_compare','bus_load'}
  result=sl20.bus(action,a);
 otherwise,error('SL20:Action','Unknown tool %s',action);
end
end
function ok=samefile(a,b)
ok=strcmpi(char(java.io.File(a).getCanonicalPath()),char(java.io.File(b).getCanonicalPath()));
end