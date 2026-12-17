function [objects,changes,stats]=buschanges(x,y)
% Compare definitions by object name, then immediate field name.
% Nested definitions get their own records. Propagate change flags to parents.
p={'对齐','数据作用域','头文件','对象说明'};
f={'字段名','顺序','类型','维度','维度模式','复实','单位','下限','上限','字段说明'};
names=union(x.names,y.names);names=names(:);
[~,a]=ismember(names,x.names);[~,b]=ismember(names,y.names);
n=numel(names);objects=cell(n,7);changes=cell(n,1);refs=cell(n,1);
direct=false(n,1);moved=false(n,1);counts=zeros(1,3);
for i=1:n
 k=names{i};o=cell(0,10);v=o;status='相同';d=cell(0,6);
 if a(i),o=x.fields{a(i)};end
 if b(i),v=y.fields{b(i)};end
 if ~a(i)
  status='仅新版定义';
 elseif ~b(i)
  status='仅基线定义';
 else
  for j=find(~strcmp(x.props(a(i),:),y.props(b(i),:)))
   d(end+1,:)={k,'','属性变化',p{j},x.props{a(i),j},y.props{b(i),j}};
  end
 end
 [~,ix]=ismember(o(:,1),v(:,1));added=setdiff((1:size(v,1))',ix);
 for j=1:size(o,1)
  t=ix(j);
  if t==0
   d(end+1,:)={k,o{j,1},'仅基线字段','',fmt(o(j,:),f),''};
   counts(1)=counts(1)+1;
  else
   ids=find(~strcmp(o(j,:),v(t,:)));
   if ~isempty(ids),counts(3)=counts(3)+1;end
   for q=ids(:)'
    d(end+1,:)={k,o{j,1},'字段变化',f{q},o{j,q},v{t,q}};
   end
  end
 end
 for j=added(:)'
  d(end+1,:)={k,v{j,1},'仅新版字段','','',fmt(v(j,:),f)};
 end
 counts(2)=counts(2)+numel(added);
 if strcmp(status,'相同') && ~isempty(d),status='直接变化';end
 direct(i)=~strcmp(status,'相同');
 refs{i}=unique(regexprep([o(:,3);v(:,3)],'^\s*Bus:\s*',''));
 objects(i,:)={k,status,num2str(size(o,1)),num2str(size(v,1)),num2str(size(d,1)),'',''};
 changes{i}=d;
end
if isempty(changes),changes=cell(0,6);else,changes=vertcat(changes{:});end
for j=1:n
 [~,q]=ismember(refs{j},names);refs{j}=q(q>0);
end
while true
 prev=moved;seen=direct|moved;
 for i=1:n,moved(i)=any(seen(refs{i}));end
 if isequal(prev,moved),break;end
end
for i=1:n
 if moved(i)
  q=refs{i};objects{i,6}=strjoin(names(q(seen(q))),', ');
  if ~direct(i),objects{i,2}='仅下级变化';end
 end
 objects{i,7}=num2str(direct(i)||moved(i));
end
[~,order]=sort(~(direct|moved));objects=objects(order,:);
stats=[numel(x.names),numel(y.names),sum(a>0 & b>0 & direct),sum(~direct&moved),sum(b==0),sum(a==0),counts];
end
function v=fmt(row,labels)
v=strjoin(strcat(labels(2:end),'=',row(2:end)),' | ');
end