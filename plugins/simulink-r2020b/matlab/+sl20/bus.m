function r=bus(action,a)
if strcmp(action,'bus_load')
 % Explicit trusted MAT import, fresh names only, no substitution.
 f=a.file;w=whos('-file',f);names={w(strcmp({w.class},'Simulink.Bus')).name};assert(~isempty(names),'No Bus objects in this MAT.');
 c=intersect(names,evalin('base','who'));assert(isempty(c),'Name collision, no import: %s',strjoin(c,', '));
 data=load(f,names{:});sl20.busdefs(data);
 for j=1:numel(names),assignin('base',names{j},data.(names{j}));end
 r.loaded=names;return
end
s=sl20.busdefs;
if strcmp(action,'bus_read')
 r.count=numel(s.names);r.names=s.names;
 if isfield(a,'name')
  j=find(strcmp(s.names,a.name));assert(isscalar(j),'Object not found');
  r.columns={'name','order','dataType','dimensions','dimensionMode','complexity','unit','min','max','description'};r.fields=s.fields{j};
 end
else
 f=a.file;w=whos('-file',f);names={w(strcmp({w.class},'Simulink.Bus')).name};
 if ~isempty(names),old=sl20.busdefs(load(f,names{:}));
 else,error('Provide a MAT with top-level Simulink.Bus objects.');end
 [obj,d,stats]=sl20.buschanges(old,s);r.stats=stats;r.objectCount=size(obj,1);r.differenceRows=size(d,1);
 if isfield(a,'name'),obj=obj(strcmp(obj(:,1),a.name),:);d=d(strcmp(d(:,1),a.name),:);end
 r.objects=obj(1:min(150,end),:);r.changes=d(1:min(200,end),:);
end
assert(isequaln(s,sl20.busdefs),'Base bus definitions changed during read.');
end