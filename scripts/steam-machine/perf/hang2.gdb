set pagination off
set print thread-events off
set confirm off
handle SIGPIPE nostop noprint
handle SIGUSR1 nostop noprint
run
echo \n=== STOP1\n
print (unsigned long long)'ps2::frame_count()'()
echo render ring (buf cap / head / tail / posted freed cw pw):\n
x/2gx &'ps2::gs::queue::(anonymous namespace)::g_render'
x/1gx (char*)&'ps2::gs::queue::(anonymous namespace)::g_render'+64
x/1gx (char*)&'ps2::gs::queue::(anonymous namespace)::g_render'+128
x/4wx (char*)&'ps2::gs::queue::(anonymous namespace)::g_render'+192
x/4wx (char*)&'ps2::gs::queue::(anonymous namespace)::g_render'+256
echo vu ring:\n
x/2gx &'ps2::gs::queue::(anonymous namespace)::g_vu'
x/1gx (char*)&'ps2::gs::queue::(anonymous namespace)::g_vu'+64
x/1gx (char*)&'ps2::gs::queue::(anonymous namespace)::g_vu'+128
x/4wx (char*)&'ps2::gs::queue::(anonymous namespace)::g_vu'+192
x/4wx (char*)&'ps2::gs::queue::(anonymous namespace)::g_vu'+256
echo presented / posted_presents:\n
x/1wx &'ps2::gs::g_presented'
x/1wx &'ps2::gs::g_posted_presents'
thread apply all bt 8
thread 13
frame 1
info registers rdi rsi rbx r12 r13 r14 r15
thread 12
frame 1
info registers rdi rsi rbx r12 r13 r14 r15
kill
quit
