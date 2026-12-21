import "X11/Xlib.h";
import "X11/keysym.h";
import "X11/cursorfont.h";

import "stdio.h";
import "stdlib.h";
import "signal.h";
import "unistd.h";
import "string.h";


extern void _exit(i32 code);

Atom wm_delete;
Atom wm_protocols;

i32 on_startup_err(Display! d, XErrorEvent* e) {
    // note for anyone wondering: when we use C we should always use * since we can't be certain if it's null or not, but display because i am 100% sure i used !,
    // ! its like a promise to the compiler that the pointer will never be null :D (so ! is kinda tricky when handling C libs)
    if (e->error_code == BadAccess) {
        fprintf(stderr, "NWM ERR: ANOTHER WINDOW MANAGER IS RUNNING !!!!\n");
        exit(1);
    }

    return 0;
}

i32 max(i32 a , i32 b) {
    if (a > b) return a;
    return b;
}

i32 on_err(Display! d, XErrorEvent* e) {
    if (BadWindow == e->error_code) return 0;
    
    printf("NWM ERR: X error %d (request%d)\n",e->error_code, e->request_code);
    return 0;
}

void set_bg(Display! dpy , Window root, u8* color) {
    XColor c;
    XColor exact;

    if (XAllocNamedColor(dpy,DefaultColormap(dpy,DefaultScreen(dpy)),color,&c,&exact) == 0 ) {
        fprintf(stderr, "NWM ERR: bad color %s\n",color);
        return;
    }

    XSetWindowBackground(dpy,root,c.pixel);
    XClearWindow(dpy,root);
}

void focus(Display! dpy, Window w) {
    XSetInputFocus(dpy,w,RevertToPointerRoot,CurrentTime);
}

void close_window(Display! dpy, Window w) {
    Atom* protos;
    i32 n;
    bool polite := false;

    if (XGetWMProtocols(dpy,w,&protos,&n) != 0) {
        for (i32 i := 0; i < n; i++) {
            if (protos[i] == wm_delete) {
                polite := true;
            }
        }
        XFree(protos);
    }

    if (!polite) {
        XKillClient(dpy,w);
        return;
    }


    // yes i know.. fuck nullC compiler , but give me a fucking break it's a toy compiler not gcc
    XEvent ev;
    memset(&ev,0,sizeof(XEvent));

    XClientMessageEvent* cm := (XClientMessageEvent*)&ev;
    cm->type            := ClientMessage;
    cm->window          := w;
    cm->message_type    := wm_protocols;
    cm->format          := 32;
    cm->data.l[0]       := (i64)wm_delete;
    cm->data.l[1]       := (i64)CurrentTime;

    XSendEvent(dpy,w,False,NoEventMask,&ev);


}

void set_wm_name(Display! dpy, Window root,u8* name) {
    Window check := XCreateSimpleWindow(dpy,root,0,0,1,1,0,0,0);

    Atom net_check  := XInternAtom(dpy,"_NET_SUPPORTING_WM_CHECK",False);
    Atom net_name   := XInternAtom(dpy,"_NET_WM_NAME",False);
    Atom utf8       := XInternAtom(dpy,"UTF8_STRING",False);
    Atom win_type   := XInternAtom(dpy,"WINDOW",False);

    XChangeProperty(dpy,root,net_check,win_type,32,PropModeReplace,(u8*)& check,1);
    XChangeProperty(dpy,check,net_check,win_type,32,PropModeReplace,(u8*)& check,1);

    XChangeProperty(dpy,check,net_name,utf8,8,PropModeReplace,name,(i32)strlen(name));
    XStoreName(dpy,check,name);

}

void spawn(Display! dpy,u8* cmd) {
    if (fork() == 0) {
        close(ConnectionNumber(dpy));
        setsid();
        execlp(cmd,cmd,(u8*)null);
        _exit(1);
    }
}


# actions
void spawn_cmd(Display! dpy, Window w, u8* cmd) {
    spawn(dpy,cmd);
}

void kill_win(Display! dpy, Window w, u8* cmd) {
    if (w == None) return;
    close_window(dpy,w);
}

void quit(Display! dpy, Window w, u8* cmd) {
    XCloseDisplay(dpy);
    exit(0);
}

# key bindings
struct Key {
    u32 mod;
    KeySym sym;
    fn void(Display!, Window, u8*) action;
    u8* arg;
}


Key keys[64];
i32 nkeys := 0;

void bind(u32 mod, KeySym sym, fn void(Display!, Window, u8*) action, u8* arg) {
    if (nkeys >= 64) return;

    keys[nkeys].mod     := mod;
    keys[nkeys].sym     := sym;
    keys[nkeys].action  := action;
    keys[nkeys].arg     := arg;

    nkeys++;

}

# main drivers 

import "config.nc"; // i know u r confused, but this is a nullC compiler "features"..
i32 main() {
    Display! dpy := XOpenDisplay(0x0) ?? return 1;
    Window root  := DefaultRootWindow(dpy);

    wm_protocols := XInternAtom(dpy,"WM_PROTOCOLS",False);
    wm_delete := XInternAtom(dpy,"WM_DELETE_WINDOW",False);

    XSetErrorHandler(on_startup_err);
    XSelectInput(dpy,root,SubstructureRedirectMask | SubstructureNotifyMask);
    XSync(dpy,False);
    XSetErrorHandler(on_err);

    set_wm_name(dpy,root,"nwm"); // null window manager :)
    XDefineCursor(dpy,root,XCreateFontCursor(dpy,XC_left_ptr));
    set_bg(dpy,root,BG_COLOR);

    // keys
    //XGrabKey(dpy,(i32)XKeysymToKeycode(dpy,XK_Return),MOD,root,True,GrabModeAsync,GrabModeAsync);
    //XGrabKey(dpy,(i32)XKeysymToKeycode(dpy,XK_q),MOD,root,True,GrabModeAsync,GrabModeAsync);

    config_keys();
    for (i32 i := 0; i < nkeys; i++) {
        XGrabKey(
            dpy,
            (i32)XKeysymToKeycode(dpy,keys[i].sym),
            keys[i].mod,
            root,
            True,
            GrabModeAsync,
            GrabModeAsync
        );
    }



    XGrabButton(dpy,1,MOD,root,True,ButtonPressMask | ButtonReleaseMask | PointerMotionMask,GrabModeAsync,GrabModeAsync,None,None);
    XGrabButton(dpy,3,MOD,root,True,ButtonPressMask | ButtonReleaseMask | PointerMotionMask,GrabModeAsync,GrabModeAsync,None,None);



    XButtonEvent start;
    start.subwindow := None;
    XWindowAttributes attr;
    signal(SIGCHLD,SIG_IGN);
    XEvent ev;
    while (XNextEvent(dpy,&ev) == 0) {
        if (ev.type == MapRequest) {
            Window w := ev.xmaprequest.window;
            XSelectInput(dpy,w,EnterWindowMask);
            XMapWindow(dpy,w);
            XRaiseWindow(dpy,w);
            focus(dpy,w);
        }

        if (ev.type == ConfigureRequest) {
            XConfigureRequestEvent! r := &ev.xconfigurerequest ;
            XWindowChanges wc;
            wc.x            := r->x;
            wc.y            := r->y;
            wc.width        := r->width;
            wc.height       := r->height;
            wc.border_width := r->border_width;
            wc.sibling      := r->above;
            wc.stack_mode   := r->detail;
            XConfigureWindow(dpy,r->window, (u32)r->value_mask,&wc);
        }

        if (ev.type == EnterNotify) {
            focus(dpy,ev.xcrossing.window);
        }

        if (ev.type == KeyPress) {
            KeySym k := XLookupKeysym(&ev.xkey,0);
            u32 mods  := ev.xkey.state & (ShiftMask | ControlMask | Mod1Mask | Mod4Mask);

            for (i32 i := 0; i < nkeys; i++) {
                if (k == keys[i].sym && mods == keys[i].mod)
                    keys[i].action(dpy,ev.xkey.subwindow,keys[i].arg);
            }
        }

        if (ev.type == ButtonPress && ev.xbutton.subwindow != None) {
            XGetWindowAttributes(dpy,ev.xbutton.subwindow,&attr);
            XRaiseWindow(dpy,ev.xbutton.subwindow);
            start := ev.xbutton;
        }

        if (ev.type == MotionNotify && start.subwindow != None) {

            while (XCheckTypedEvent(dpy,MotionNotify,&ev) != 0) {}

            i32 dx := ev.xmotion.x_root - start.x_root;
            i32 dy := ev.xmotion.y_root - start.y_root;
        
            if (1 == start.button) XMoveWindow(dpy,start.subwindow,attr.x + dx, attr.y + dy);
            else {
                XResizeWindow(dpy,start.subwindow,
                    (u32)max(20,attr.width  + dx),
                    (u32)max(20,attr.height + dy)
                );
            }
        }

        if (ev.type == ButtonRelease) {
            start.subwindow := None;
        }
    }

    return 0;

}