function r=simcheck(a,check)
m=a.model;validateattributes(a.stop,{'numeric'},{'scalar','finite','positive'});
in=Simulink.SimulationInput(m);
if isfield(a,'dataset')
 data=load(a.dataset,'ds');assert(isa(data.ds,'Simulink.SimulationData.Dataset'));in=in.setExternalInput(data.ds);
end
in=in.setModelParameter('StartTime','0','StopTime',num2str(a.stop,16),'SaveOutput','on','SaveFormat','Dataset','OutputSaveName','yout','AlgebraicLoopMsg','error');
out=sim(in);y=out.get('yout');r.outputs=y.getElementNames;r.stop=a.stop;
pp=find_system(m,'SearchDepth',1,'BlockType','Outport');assert(numel(pp)==y.numElements,'One output dataset element per root Outport is required.');
for i=1:numel(pp),r.outputs{str2double(get_param(pp{i},'Port'))}=get_param(pp{i},'Name');end
if ~check,return;end
rows=cell(1,numel(a.checks));assert(~isempty(rows),'Missing assertions');r.pass=true;
for k=1:numel(rows)
 if iscell(a.checks),c=a.checks{k};else,c=a.checks(k);end
 n=strsplit(c.signal,'.');ix=find(strcmp(r.outputs,n{1}));assert(isscalar(ix),'Missing or ambiguous root outport %s',n{1});obj=y.getElement(ix);ts=obj.Values;
 for j=2:numel(n),ts=ts.(n{j});end
 assert(isa(ts,'timeseries')&&numel(ts.Time)==numel(ts.Data),'Need a scalar timeseries output.');
 assert(c.start>=0&&c.start<=c.finish&&c.finish<=a.stop&&c.min<=c.max&&ismember(c.mode,{'all','any'}),'Bad check window, bounds or mode');
 ii=ts.Time>=c.start-1e-9&ts.Time<=c.finish+1e-9;values=double(ts.Data(ii));good=isfinite(values)&values>=c.min&values<=c.max;
 pass=~isempty(values)&&all(isfinite(values))&&((strcmp(c.mode,'all')&&all(good))||(strcmp(c.mode,'any')&&any(good)));
 rows{k}=struct('check',c,'pass',pass,'samples',numel(values),'observedMin',min(values),'observedMax',max(values));
 r.pass=r.pass&&pass;
end
r.assertions=rows;
end