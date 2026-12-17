function path=block(m,key)
assert(isvarname(m)&&bdIsLoaded(m),'Load the target model first.');
if isempty(key)||strcmp(key,'root')||strcmp(key,m),path=m;return;end
if startsWith(key,'blk_') && ~isempty(regexp(key,'^blk_\d+$','once'))
 path=Simulink.ID.getFullName([m ':' key(5:end)]);
elseif startsWith(key,[m '/']),path=key;
else,path=[m '/' key];end
assert(strcmp(bdroot(path),m),'Selection outside target model.');
path=getfullname(path);
end