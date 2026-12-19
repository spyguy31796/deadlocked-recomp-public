set pagination off
set print thread-events off
set confirm off
handle SIGPIPE nostop noprint
handle SIGUSR1 nostop noprint
run
echo \n=== STOP1\n
print (unsigned long long)'ps2::frame_count()'()
thread apply all bt 12
continue
echo \n=== STOP2\n
print (unsigned long long)'ps2::frame_count()'()
thread apply all bt 12
kill
quit
