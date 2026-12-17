function r=inspect(action,a)
m=a.model;scope=sl20.block(m,opt(a,'scope','root'));r=struct('scope',scope,'dirty',get_param(m,'Dirty'));
if strcmp(action,'model_query_params')
 names=cellstr(a.names);assert(numel(names)<=60,'Too many parameters.');
 r.values=struct;
 for j=1:numel(names)
  n=names{j};assert(isvarname(n),'Invalid parameter name.');v=get_param(scope,n);
  if ~(isnumeric(v)||islogical(v)||ischar(v)||isstring(v)||iscellstr(v)),v=['<' class(v) '>'];end
  r.values.(n)=v;
 end
 return
end
if strcmp(action,'model_find'),depth=opt(a,'depth',100);else,depth=opt(a,'depth',1);end
validateattributes(depth,{'numeric'},{'scalar','integer','>=',1,'<=',200});
follow='off';if opt(a,'follow',false),follow='on';end
h=find_system(get_param(scope,'Handle'),'SearchDepth',depth,'LookUnderMasks','all','FollowLinks',follow,'FindAll','on','Type','block');
h=h(:);h(h==get_param(scope,'Handle'))=[];r.total=numel(h);
if isempty(h),bt={};names={};else,bt=cellstr(get_param(h,'BlockType'));names=cellstr(get_param(h,'Name'));end
if strcmp(action,'model_overview')
 r.file=get_param(m,'FileName');r.step=get_param(m,'FixedStep');r.solver=get_param(m,'Solver');
 r.inputs=sum(strcmp(bt,'Inport'));r.outputs=sum(strcmp(bt,'Outport'));r.subsystems=names(strcmp(bt,'SubSystem'));
 t=unique(bt);r.types=struct;for j=1:numel(t),r.types.(matlab.lang.makeValidName(t{j}))=sum(strcmp(bt,t{j}));end
 return
end
if strcmp(action,'model_check')
 r.openInputs=0;r.openOutputs=0;r.unresolved=0;r.inactive=0;r.overlaps=0;r.dangling=0;
 issues=cell(0,2);rect=zeros(numel(h),4);pars=zeros(numel(h),1);
 for j=1:numel(h)
  k=h(j);link=get_param(k,'StaticLinkStatus');q=get_param(k,'PortHandles');
  if ismember(link,{'unresolved','inactive'}),r.(link)=r.(link)+1;issues(end+1,:)={getfullname(k),link};end
  for side={'Inport','Outport'}
   nm='openInputs';if strcmp(side{1},'Outport'),nm='openOutputs';end
   for z=q.(side{1})(:)'
    line=get_param(z,'Line');
    if line<=0
     r.(nm)=r.(nm)+1;issues(end+1,:)={getfullname(k),[side{1} ' ' num2str(get_param(z,'PortNumber'))]};
    elseif strcmp(side{1},'Outport') && any(get_param(line,'DstPortHandle')<0)
     r.dangling=r.dangling+1;issues(end+1,:)={getfullname(k),'dangling branch'};
    end
   end
  end
  rect(j,:)=get_param(k,'Position');pars(j)=get_param(get_param(k,'Parent'),'Handle');
 end
 [s,ord]=sort(pars);cuts=[1;find(diff(s)~=0)+1;numel(h)+1];
 for k=1:numel(cuts)-1
  ids=ord(cuts(k):cuts(k+1)-1);[~,z]=sort(rect(ids,1));ids=ids(z);
  for j=1:numel(ids)
   u=ids(j);x=rect(u,:);v=ids(j+1:end);v=v(rect(v,1)<x(3)&rect(v,2)<x(4)&rect(v,4)>x(2));
   for w=v(:)',r.overlaps=r.overlaps+1;issues(end+1,:)={getfullname(h(u)),['overlap ' getfullname(h(w))]};end
  end
 end
 r.count=size(issues,1);r.issues=issues(1:min(100,end),:);r.connectivityOK=(r.openInputs+r.openOutputs+r.dangling+r.unresolved==0);return
end
if isfield(a,'type'),h=h(strcmp(bt,a.type));end
if isfield(a,'text')&&~isempty(h)
 values=cellstr(get_param(h,'Name'));h=h(contains(values,a.text,'IgnoreCase',true));
end
r.matches=numel(h);offset=opt(a,'offset',0);limit=opt(a,'limit',80);
validateattributes(offset,{'numeric'},{'integer','scalar','nonnegative'});validateattributes(limit,{'numeric'},{'integer','scalar','>=',1,'<=',500});
h=h(1+offset:min(end,offset+limit));rows=cell(numel(h),1);
for j=1:numel(h)
 k=h(j);b=struct('path',getfullname(k),'id',blockid(k,m),'type',get_param(k,'BlockType'),'position',get_param(k,'Position'),'link',get_param(k,'StaticLinkStatus'),'reference',get_param(k,'ReferenceBlock'));
 pc=get_param(k,'PortConnectivity');from={};
 for l=1:numel(pc)
  t=pc(l);if isempty(t.SrcBlock),continue;end
  if t.SrcBlock<0,src='open';else,src=[blockid(t.SrcBlock,m) '.y' num2str(t.SrcPort+1)];end
  from(end+1,:)={char(t.Type),src};
 end
 b.inputs=from;
 if ismember(b.type,{'From','Goto'}),b.tag=get_param(k,'GotoTag');end
 if ismember(b.type,{'Inport','Outport'}),b.port=get_param(k,'Port');b.dataType=get_param(k,'OutDataTypeStr');end
 rows{j}=b;
end
r.blocks=rows;r.returned=numel(h);
end
function x=blockid(h,m)
s=Simulink.ID.getSID(h);
if startsWith(s,[m ':'])&&~isempty(regexp(s,'^[^:]+:\d+$','once')),x=['blk_' extractAfter(s,':')];else,x=getfullname(h);end
end
function v=opt(a,n,d)
if isfield(a,n),v=a.(n);else,v=d;end
end