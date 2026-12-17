function r=edit(a)
% All operations on a separate new copy. No global layout of existing blocks.
src=a.model;orig=sl20.block(src,opt(a,'scope','root'));
[m,file]=sl20.clone(src,a.output);
try
 s=[m orig(numel(src)+1:end)];ops=a.operations;refs=struct;
 if ~strcmp(s,m),assert(strcmp(get_param(s,'LinkStatus'),'none'),'Edit only a local scope.');end
 kids=find_system(s,'SearchDepth',1,'Type','block');kids(strcmp(kids,s))=[];
 y=80;for i=1:numel(kids),p=get_param(kids{i},'Position');y=max(y,p(4)+80);end
 count=0;
 for i=1:numel(ops)
  if iscell(ops),o=ops{i};else,o=ops(i);end
  switch o.op
   case 'add_block'
    assert(ismember(o.type,{'Gain','Sum','Constant','Terminator','Inport','Outport','Logic','SubSystem','UnitDelay','Switch','DataTypeConversion','BusSelector','BusCreator','Goto','From','Product','Ground','Saturate','Mux','Demux','RelationalOperator','Memory'}),'Unsupported block.');
    assert(isvarname(o.name),'Use a valid unique identifier.');
    x=90+mod(count,5)*205;v=y+floor(count/5)*110;count=count+1;
    h=add_block(['built-in/' o.type],[s '/' o.name],'Position',[x v x+110 v+46]);
    if isfield(o,'ref'),assert(isvarname(o.ref)&&~isfield(refs,o.ref),'Duplicate ref');refs.(o.ref)=getfullname(h);end
    configure(h,opt(o,'params',struct));
   case 'configure'
    configure(resolve(m,s,o.block,refs),o.params);
   case 'delete_block'
    h=resolve(m,s,o.block,refs);ph=get_param(h,'PortHandles');
    for z=[ph.Inport(:);ph.Outport(:)]',assert(get_param(z,'Line')<=0,'Disconnect before deleting.');end
    delete_block(h);
   case {'connect','disconnect'}
    t=regexp(o.target,'^(.+)\.y(\d+)\s*->\s*(.+)\.u(\d+)$','tokens','once');assert(numel(t)==4,'Use #ref.y1 -> blk_2.u1');
    b=get_param(resolve(m,s,t{1},refs),'PortHandles');c=get_param(resolve(m,s,t{3},refs),'PortHandles');u=b.Outport(str2double(t{2}));v=c.Inport(str2double(t{4}));
    if strcmp(o.op,'connect'),add_line(s,u,v,'autorouting','on');else,delete_line(s,u,v);end
   otherwise,error('SL20:Op','Unsupported operation %s',o.op);
  end
 end
 check=sl20.inspect('model_check',struct('model',m,'scope',s));
 if opt(a,'strict',true),assert(check.connectivityOK&&~check.overlaps,'Review required. Open inputs %d, outputs %d, dangling %d, unresolved %d, overlaps %d.',check.openInputs,check.openOutputs,check.dangling,check.unresolved,check.overlaps);end
 save_system(m);r=struct('file',file,'model',m,'scope',s,'refs',refs,'checks',check);
catch ex
 close_system(m,0);if isfile(file),delete(file);end;rethrow(ex);
end
end
function h=resolve(m,s,key,refs)
if startsWith(key,'#'),h=refs.(key(2:end));else,h=sl20.block(m,key);end
assert(strcmp(get_param(h,'Parent'),s),'Operation outside selected scope.');
end
function configure(h,d)
allowed={'Position','Value','Gain','Inputs','Outputs','SampleTime','InitialCondition','OutDataTypeStr','Operator','Threshold','Criteria','GotoTag','OutputSignals','Port','UpperLimit','LowerLimit','ShowName','BackgroundColor'};
n=fieldnames(d);for k=1:numel(n)
 p=n{k};v=d.(p);assert(ismember(p,allowed),'Unsupported parameter %s',p);
 if strcmp(p,'Position'),validateattributes(v,{'numeric'},{'numel',4,'finite'});v=reshape(v,1,4);assert(all(v(3:4)>v(1:2)));
 elseif isnumeric(v),v=mat2str(v,17);
 else,assert(ischar(v)&&~isempty(regexp(v,'^[a-zA-Z0-9_.,: /+*~=<>-]+$','once')),'Use simple literal or variable name.');end
 set_param(h,p,v);
end
end
function v=opt(a,n,d)
if isfield(a,n),v=a.(n);else,v=d;end
end