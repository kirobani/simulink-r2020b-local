function s=busdefs(data)
% Serialize only values, never handles. With no argument, take a read-only
% inventory of Simulink.Bus objects in the current MATLAB base workspace.
if nargin==0
 w=evalin('base','whos'); names=sort({w(strcmp({w.class},'Simulink.Bus')).name});
else
 names=sort(fieldnames(data));
end
s.names=names(:);s.props=cell(numel(names),4);s.fields=cell(numel(names),1);
for i=1:numel(names)
 name=names{i};
 if nargin==0
  assert(isvarname(name),'Invalid bus name');
  b=evalin('base',name);
 else
  b=data.(name);
 end
 assert(isa(b,'Simulink.Bus')&&isscalar(b),'Expected a scalar Simulink.Bus: %s',name);
 s.props(i,:)={val(b.Alignment),val(b.DataScope),val(b.HeaderFile),val(b.Description)};
 elt=b.Elements;
 rows=cell(numel(elt),10);
 for k=1:numel(elt)
  e=elt(k);
  rows(k,:)={e.Name,sprintf('%d',k),e.DataType,val(e.Dimensions),val(e.DimensionsMode),val(e.Complexity),val(e.Unit),val(e.Min),val(e.Max),val(e.Description)};
 end
 s.fields{i}=rows;
end
end
function y=val(x)
if isnumeric(x)||islogical(x),y=mat2str(x,17);else,y=char(x);end
end