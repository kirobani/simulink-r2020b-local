function sl20_test
folder=tempname;mkdir(folder);m='SL20_Fixture';assert(~bdIsLoaded(m));new_system(m);set_param(m,'Solver','FixedStepDiscrete','FixedStep','0.005');
add_block('built-in/Constant',[m '/Ref'],'Value','3','SampleTime','0.005','Position',[50 60 95 90]);
add_block('built-in/Outport',[m '/Y'],'Position',[520 68 550 82]);add_line(m,'Ref/1','Y/1');
save_system(m,fullfile(folder,[m '.slx']));close_system(m,0);
sl20_run('model_open',struct('file',fullfile(folder,[m '.slx'])));
a=struct('model',m);q=sl20_run('model_read',a);assert(q.matches==2);
x=q.blocks{1}.id;y=q.blocks{2}.id;if strcmp(q.blocks{1}.type,'Outport'),[x,y]=deal(y,x);end
s=struct('model',m,'scope',x,'names',{{'Value'}});v=sl20_run('model_query_params',s);assert(strcmp(v.values.Value,'3'));
a.output=fullfile(folder,'SL20_Clone.slx');
a.operations={struct('op','disconnect','target',[x '.y1 -> ' y '.u1']),struct('op','add_block','type','Gain','name','Scale','ref','g','params',struct('Gain','2','Position',[245 52 310 98])),struct('op','connect','target',[x '.y1 -> #g.u1']),struct('op','connect','target',['#g.y1 -> ' y '.u1'])};
z=sl20_run('model_edit',a);assert(z.checks.connectivityOK);assert(strcmp(get_param(m,'Dirty'),'off'));disp('READ EDIT CHECK OK');
a.output=fullfile(folder,'SL20_Fail.slx');a.operations=a.operations(1);fail=false;
try,sl20_run('model_edit',a);catch,fail=true;end
assert(fail&&~isfile(a.output)&&~bdIsLoaded('SL20_Fail'));disp('rollback OK');
c=struct('signal','Y','start',0,'finish',.1,'min',6,'max',6,'mode','all');
b=struct('model',z.model,'stop',.1,'checks',c);r=sl20_run('model_test',b);assert(r.pass);
b.checks.mode='any';b.checks.max=7;b.checks.min=7;r=sl20_run('model_test',b);assert(~r.pass);
close_system(m,0);close_system(z.model,0);
disp('SL20_TEST_PASS')
end