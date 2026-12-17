function sl20_worker
d=getenv('SL20_QUEUE');assert(isfolder(d));t=tic;
assert(strcmp(version('-release'),'2020b'),'Select MATLAB R2020b through SL20_MATLAB.');
while toc(t)<1800
 if isfile(fullfile(d,'STOP')),break;end
 f=fullfile(d,'request.json');
 if ~isfile(f),pause(.1);continue;end
 raw=fileread(f);delete(f);t=tic;
 try
  q=jsondecode(raw);captured=evalc('data=sl20_run(q.tool,q.args);');
  answ=jsonencode(struct('ok',true,'data',data));
 catch ex
  answ=jsonencode(struct('ok',false,'error',getReport(ex,'basic','hyperlinks','off')));
 end
 fid=fopen(fullfile(d,'response.tmp'),'wb');assert(fid>0);fwrite(fid,unicode2native(answ,'UTF-8'),'uint8');fclose(fid);
 movefile(fullfile(d,'response.tmp'),fullfile(d,'response.json'));
end
end