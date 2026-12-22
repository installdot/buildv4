// Tweak.xm - Soul Knight Prequel (UnityFramework / IL2CPP) runtime dumper
//
// Static analysis of the shipped binary only reaches the AOT layers: the game's
// own gameplay code lives in HybridCLR hot-update assemblies that are decrypted
// at runtime from code_dll.bundle. This tweak captures them plus the traffic.
//
// Dumps into <App>/Documents/skp_dump/ :
//   runtime.log                 - what got hooked / what failed
//   schema/<assembly>.txt       - every namespace.class, its fields and methods
//                                 (this is the FULL API surface at runtime,
//                                  including hot-update assemblies)
//   distro_config_decrypted.json- the decrypted distribution config
//   rpc/all.log                 - every RPC path + payload / response
//   rpc/req<path>.json          - per-endpoint request bodies
//   session.json                - resolved token / uid / endpoint
//
// Build (Theos):
//   TARGET=iphone:clang:latest:14.0 ARCHS=arm64 make
// Inject: TrollFools / Azule / Sideloadly, or add the dylib to the app's
//         Frameworks dir and an LC_LOAD_DYLIB entry into the main binary.
//
// Hooks are resolved BY NAME at runtime (il2cpp_class_from_name +
// il2cpp_class_get_method_from_name), so no hardcoded RVAs and it survives
// game updates. IL2CPP methods are native functions whose ABI is
//   ret fn(this, arg1, ..., argN, const MethodInfo *method)
// so the hooks below match that, not the (id, SEL, ...) Objective-C shape.

#import <Foundation/Foundation.h>
#include <substrate.h>
#include <dlfcn.h>
#include <pthread.h>
#include <stdarg.h>

typedef void Il2CppDomain;
typedef void Il2CppAssembly;
typedef void Il2CppImage;
typedef void Il2CppClass;
typedef void Il2CppMethodInfo;
typedef void Il2CppObject;
typedef void Il2CppString;
typedef void Il2CppType;
typedef void Il2CppField;

struct Il2CppLib {
    Il2CppDomain *(*domain_get)();
    const Il2CppAssembly **(*domain_get_assemblies)(Il2CppDomain *, size_t *);
    void (*thread_attach)(Il2CppDomain *);
    Il2CppAssembly *(*domain_assembly_open)(Il2CppDomain *, const char *);
    Il2CppImage *(*assembly_get_image)(Il2CppAssembly *);
    const char *(*image_get_name)(Il2CppImage *);
    const char *(*image_get_filename)(Il2CppImage *);
    size_t (*image_get_class_count)(Il2CppImage *);
    Il2CppClass *(*image_get_class)(Il2CppImage *, size_t);
    Il2CppClass *(*class_from_name)(Il2CppImage *, const char *, const char *);
    Il2CppMethodInfo *(*class_get_method_from_name)(Il2CppClass *, const char *, int);
    const void *(*class_get_methods)(Il2CppClass *, void **);
    const void *(*class_get_fields)(Il2CppClass *, void **);
    const char *(*method_get_name)(Il2CppMethodInfo *);
    const char *(*class_get_name)(Il2CppClass *);
    const char *(*class_get_namespace)(Il2CppClass *);
    const char *(*field_get_name)(Il2CppField *);
    const char *(*type_get_name)(Il2CppType *);
    Il2CppObject *(*runtime_invoke)(Il2CppMethodInfo *, void *, void **, Il2CppObject **);
    Il2CppString *(*string_new)(const char *);
    int32_t (*string_length)(Il2CppString *);
    uint16_t *(*string_chars)(Il2CppString *);
    Il2CppField *(*class_get_field_from_name)(Il2CppClass *, const char *);
    void (*field_get_value)(Il2CppField *, void *, void *);
    void (*field_static_get_value)(Il2CppField *, void *);
    Il2CppObject *(*field_get_value_object)(Il2CppField *, void *);
    uint32_t (*gchandle_new)(Il2CppObject *, bool);
    Il2CppObject *(*gchandle_get_target)(uint32_t);
    void (*gchandle_free)(uint32_t);
    void (*gc_disable)();
    size_t (*method_get_param_count)(Il2CppMethodInfo *);
    Il2CppType *(*method_get_param)(Il2CppMethodInfo *, uint32_t);
    Il2CppType *(*method_get_return_type)(Il2CppMethodInfo *);
    Il2CppObject *(*type_get_object)(Il2CppType *);
    void (*free)(void *);
};

static Il2CppLib g;
static Il2CppDomain *g_domain;
static Il2CppImage *g_imgCSharp;

static NSString *g_dir;
static NSLock *g_lock;
static FILE *g_log, *g_rpc;

// ------------------------------------------------------------------- helpers
static void Log(NSString *fmt, ...) {
    if (!g_log) return;
    va_list ap; va_start(ap, fmt);
    NSString *s = [[NSString alloc] initWithFormat:fmt arguments:ap];
    va_end(ap);
    [g_lock lock];
    fprintf(g_log, "%s\n", [s UTF8String]); fflush(g_log);
    [g_lock unlock];
}

static NSString *ToNSString(Il2CppString *s) {
    if (!s) return nil;
    int32_t len = g.string_length(s);
    uint16_t *chars = g.string_chars(s);
    return [[NSString alloc] initWithCharacters:(const unichar *)chars length:(NSUInteger)len];
}

static Il2CppClass *FindClass(Il2CppImage *img, const char *ns, const char *name) {
    return img ? g.class_from_name(img, ns, name) : NULL;
}

// ------------------------------------------------------------------ schema dump
static void DumpSchemaForImage(Il2CppImage *img) {
    const char *imgName = g.image_get_name(img);
    NSString *out = [NSString stringWithFormat:@"// %s  (%s)\n", imgName, g.image_get_filename(img)];
    size_t n = g.image_get_class_count(img);
    for (size_t i = 0; i < n; i++) {
        Il2CppClass *k = g.image_get_class(img, i);
        if (!k) continue;
        const char *ns = g.class_get_namespace(k);
        const char *cn = g.class_get_name(k);
        out = [out stringByAppendingFormat:@"\nnamespace %s { class %s {\n", ns ?: "", cn ?: "?"];
        // fields
        void *it = NULL;
        const void *f;
        while ((f = g.class_get_fields(k, &it)) != NULL) {
            Il2CppField *fl = (Il2CppField *)f;
            const char *fn = g.field_get_name(fl);
            if (fn) out = [out stringByAppendingFormat:@"  field %s;\n", fn];
        }
        // methods
        it = NULL;
        const void *m;
        while ((m = g.class_get_methods(k, &it)) != NULL) {
            Il2CppMethodInfo *mi = (Il2CppMethodInfo *)m;
            const char *mn = g.method_get_name(mi);
            if (!mn) continue;
            size_t pc = g.method_get_param_count ? g.method_get_param_count(mi) : 0;
            NSMutableString *ps = [NSMutableString string];
            for (size_t j = 0; j < pc; j++) {
                Il2CppType *pt = g.method_get_param(mi, (uint32_t)j);
                const char *tn = pt && g.type_get_name ? g.type_get_name(pt) : "?";
                if ([ps length]) [ps appendString:@", "];
                [ps appendFormat:@"%s", tn ?: "?"];
            }
            out = [out stringByAppendingFormat:@"  method %s(%@);\n", mn, ps];
        }
        out = [out stringByAppendingString:@"} }\n"];
    }
    NSString *safe = [[NSString stringWithUTF8String:imgName ?: "unknown"] stringByReplacingOccurrencesOfString:@"/" withString:@"_"];
    NSString *path = [g_dir stringByAppendingPathComponent:[NSString stringWithFormat:@"schema/%@.txt", safe]];
    [out writeToFile:path atomically:YES encoding:NSUTF8StringEncoding error:nil];
    Log(@"schema dumped %s -> %@ (%zu classes)", imgName, path, n);
}

static void DumpAllSchemas() {
    if (!g_domain || !g.domain_get_assemblies) return;
    g.thread_attach(g_domain);
    size_t count = 0;
    const Il2CppAssembly **asms = g.domain_get_assemblies(g_domain, &count);
    Log(@"assemblies: %zu", count);
    for (size_t i = 0; i < count && asms; i++) {
        Il2CppImage *img = g.assembly_get_image((Il2CppAssembly *)asms[i]);
        if (!img) continue;
        @try { DumpSchemaForImage(img); } @catch (NSException *e) { Log(@"schema err %@", e); }
    }
}

// ------------------------------------------------------------------ hooks
// HttpRPCTransport.Call(string path, string payload, int timeoutMS)
static Il2CppObject *(*orig_Call_str)(Il2CppObject *self, Il2CppString *path, Il2CppString *payload, int timeoutMS, Il2CppMethodInfo *mi);
// ByteBuffer.ReadString()
static Il2CppString *(*orig_ReadString)(Il2CppObject *self, Il2CppMethodInfo *mi);
// GameConfigParse.Decrypt(string)
static Il2CppString *(*orig_Decrypt)(Il2CppString *cipher, Il2CppMethodInfo *mi);
// Launcher.LoadHotDll()
static void (*orig_LoadHotDll)(Il2CppObject *self, Il2CppMethodInfo *mi);
// Launcher.LoadMetadataForAOTAssembly()
static void (*orig_LoadMeta)(Il2CppMethodInfo *mi);

static void AppendRPC(NSString *line) {
    if (!g_rpc) return;
    [g_lock lock];
    fprintf(g_rpc, "%s\n", [line UTF8String]); fflush(g_rpc);
    [g_lock unlock];
}

static void DumpPayload(Il2CppString *path, Il2CppString *payload) {
    NSString *p = ToNSString(path) ?: @"?";
    NSString *b = ToNSString(payload) ?: @"";
    AppendRPC([NSString stringWithFormat:@"REQ %@ %@", p, b]);
    NSString *safe = [[p stringByReplacingOccurrencesOfString:@"/" withString:@"_"]
                      stringByReplacingOccurrencesOfString:@"?" withString:@"_"];
    NSString *fp = [g_dir stringByAppendingPathComponent:[NSString stringWithFormat:@"rpc/req%@.json", safe]];
    [g_lock lock];
    FILE *f = fopen([fp fileSystemRepresentation], "a");
    if (f) { fprintf(f, "%s\n", [b UTF8String]); fclose(f); }
    [g_lock unlock];
}

static Il2CppObject *Hook_Call_str(Il2CppObject *self, Il2CppString *path, Il2CppString *payload, int timeoutMS, Il2CppMethodInfo *mi) {
    @try { DumpPayload(path, payload); } @catch (NSException *e) {}
    return orig_Call_str(self, path, payload, timeoutMS, mi);
}

static Il2CppString *Hook_ReadString(Il2CppObject *self, Il2CppMethodInfo *mi) {
    Il2CppString *ret = orig_ReadString(self, mi);
    @try { AppendRPC([NSString stringWithFormat:@"RESP %@", ToNSString(ret) ?: @""]); } @catch (NSException *e) {}
    return ret;
}

static Il2CppString *Hook_Decrypt(Il2CppString *cipher, Il2CppMethodInfo *mi) {
    Il2CppString *ret = orig_Decrypt(cipher, mi);
    @try {
        NSString *out = ToNSString(ret) ?: @"";
        NSString *fp = [g_dir stringByAppendingPathComponent:@"distro_config_decrypted.json"];
        [out writeToFile:fp atomically:YES encoding:NSUTF8StringEncoding error:nil];
        Log(@"[Decrypt] %lu chars -> %@", (unsigned long)out.length, fp);
    } @catch (NSException *e) {}
    return ret;
}

static void Hook_LoadHotDll(Il2CppObject *self, Il2CppMethodInfo *mi) {
    Log(@"[LoadHotDll] begin");
    orig_LoadHotDll(self, mi);
    Log(@"[LoadHotDll] end -> dumping schemas");
    @try { DumpAllSchemas(); } @catch (NSException *e) { Log(@"schema err %@", e); }
}

static void Hook_LoadMeta(Il2CppMethodInfo *mi) {
    Log(@"[LoadMetadataForAOTAssembly] begin");
    orig_LoadMeta(mi);
    Log(@"[LoadMetadataForAOTAssembly] end");
}

// ------------------------------------------------------------------ install
static void *Sym(const char *n) { return dlsym(RTLD_DEFAULT, n); }

static void InitIl2cpp() {
    g.domain_get = (Il2CppDomain *(*)())Sym("il2cpp_domain_get");
    g.domain_get_assemblies = (const Il2CppAssembly **(*)(Il2CppDomain *, size_t *))Sym("il2cpp_domain_get_assemblies");
    g.thread_attach = (void (*)(Il2CppDomain *))Sym("il2cpp_thread_attach");
    g.domain_assembly_open = (Il2CppAssembly *(*)(Il2CppDomain *, const char *))Sym("il2cpp_domain_assembly_open");
    g.assembly_get_image = (Il2CppImage *(*)(Il2CppAssembly *))Sym("il2cpp_assembly_get_image");
    g.image_get_name = (const char *(*)(Il2CppImage *))Sym("il2cpp_image_get_name");
    g.image_get_filename = (const char *(*)(Il2CppImage *))Sym("il2cpp_image_get_filename");
    g.image_get_class_count = (size_t (*)(Il2CppImage *))Sym("il2cpp_image_get_class_count");
    g.image_get_class = (Il2CppClass *(*)(Il2CppImage *, size_t))Sym("il2cpp_image_get_class");
    g.class_from_name = (Il2CppClass *(*)(Il2CppImage *, const char *, const char *))Sym("il2cpp_class_from_name");
    g.class_get_method_from_name = (Il2CppMethodInfo *(*)(Il2CppClass *, const char *, int))Sym("il2cpp_class_get_method_from_name");
    g.class_get_methods = (const void *(*)(Il2CppClass *, void **))Sym("il2cpp_class_get_methods");
    g.class_get_fields = (const void *(*)(Il2CppClass *, void **))Sym("il2cpp_class_get_fields");
    g.method_get_name = (const char *(*)(Il2CppMethodInfo *))Sym("il2cpp_method_get_name");
    g.class_get_name = (const char *(*)(Il2CppClass *))Sym("il2cpp_class_get_name");
    g.class_get_namespace = (const char *(*)(Il2CppClass *))Sym("il2cpp_class_get_namespace");
    g.field_get_name = (const char *(*)(Il2CppField *))Sym("il2cpp_field_get_name");
    g.type_get_name = (const char *(*)(Il2CppType *))Sym("il2cpp_type_get_name");
    g.runtime_invoke = (Il2CppObject *(*)(Il2CppMethodInfo *, void *, void **, Il2CppObject **))Sym("il2cpp_runtime_invoke");
    g.string_new = (Il2CppString *(*)(const char *))Sym("il2cpp_string_new");
    g.string_length = (int32_t (*)(Il2CppString *))Sym("il2cpp_string_length");
    g.string_chars = (uint16_t *(*)(Il2CppString *))Sym("il2cpp_string_chars");
    g.class_get_field_from_name = (Il2CppField *(*)(Il2CppClass *, const char *))Sym("il2cpp_class_get_field_from_name");
    g.field_get_value = (void (*)(Il2CppField *, void *, void *))Sym("il2cpp_field_get_value");
    g.field_static_get_value = (void (*)(Il2CppField *, void *))Sym("il2cpp_field_static_get_value");
    g.field_get_value_object = (Il2CppObject *(*)(Il2CppField *, void *))Sym("il2cpp_field_get_value_object");
    g.gchandle_new = (uint32_t (*)(Il2CppObject *, bool))Sym("il2cpp_gchandle_new");
    g.gchandle_get_target = (Il2CppObject *(*)(uint32_t))Sym("il2cpp_gchandle_get_target");
    g.gchandle_free = (void (*)(uint32_t))Sym("il2cpp_gchandle_free");
    g.gc_disable = (void (*)())Sym("il2cpp_gc_disable");
    g.method_get_param_count = (size_t (*)(Il2CppMethodInfo *))Sym("il2cpp_method_get_param_count");
    g.method_get_param = (Il2CppType *(*)(Il2CppMethodInfo *, uint32_t))Sym("il2cpp_method_get_param");
    g.method_get_return_type = (Il2CppType *(*)(Il2CppMethodInfo *))Sym("il2cpp_method_get_return_type");
    g.type_get_object = (Il2CppObject *(*)(Il2CppType *))Sym("il2cpp_type_get_object");
    g.free = (void (*)(void *))Sym("il2cpp_free");
    g_domain = g.domain_get ? g.domain_get() : NULL;
    Log(@"symbols: domain_get=%p get_assemblies=%p class_from_name=%p img_name=%p domain=%p",
        g.domain_get, g.domain_get_assemblies, g.class_from_name, g.image_get_name, g_domain);
}

static void Patch(const char *ns, const char *cls, const char *meth, int argc,
                  void *hook, void **orig) {
    Il2CppClass *k = FindClass(g_imgCSharp, ns, cls);
    if (!k) { Log(@"class %s.%s not found", ns, cls); return; }
    Il2CppMethodInfo *m = g.class_get_method_from_name(k, meth, argc);
    if (!m) { Log(@"method %s::%s/%d not found", cls, meth, argc); return; }
    void *fn = *(void **)m;   // MethodInfo.methodPointer is the first member
    MSHookFunction(fn, hook, orig);
    Log(@"hooked %s.%s::%s argc=%d at %p", ns, cls, meth, argc, fn);
}

static void InstallAll() {
    InitIl2cpp();
    if (!g.domain_get)      { Log(@"il2cpp_domain_get missing"); return; }
    if (!g.domain_get_assemblies) { Log(@"il2cpp_domain_get_assemblies missing"); return; }
    g_domain = g.domain_get();
    if (!g_domain) { Log(@"il2cpp domain not initialized yet"); return; }
    g.thread_attach(g_domain);

    size_t count = 0;
    const Il2CppAssembly **asms = g.domain_get_assemblies(g_domain, &count);
    Log(@"domain ok, assemblies=%zu", count);
    Il2CppImage *target = NULL;
    for (size_t i = 0; i < count && asms; i++) {
        Il2CppImage *img = g.assembly_get_image((Il2CppAssembly *)asms[i]);
        if (!img) continue;
        const char *nm = g.image_get_name(img);
        Log(@"  asm[%zu] = %s", i, nm ?: "?");
        if (nm && strcmp(nm, "Assembly-CSharp.dll") == 0) target = img;
    }
    g_imgCSharp = target;
    if (!g_imgCSharp) { Log(@"Assembly-CSharp image not found in domain"); return; }

    // Confirm the classes really live in this image before hooking.
    Il2CppClass *k = FindClass(g_imgCSharp, "ChillyRoom.RPC", "HttpRPCTransport");
    Log(@"probe HttpRPCTransport = %p", k);
    Patch("ChillyRoom.RPC", "HttpRPCTransport", "Call", 3, (void *)Hook_Call_str, (void **)&orig_Call_str);
    Patch("ChillyRoom.RPC", "ByteBuffer", "ReadString", 0, (void *)Hook_ReadString, (void **)&orig_ReadString);
    Patch("", "GameConfigParse", "Decrypt", 1, (void *)Hook_Decrypt, (void **)&orig_Decrypt);
    Patch("", "Launcher", "LoadHotDll", 0, (void *)Hook_LoadHotDll, (void **)&orig_LoadHotDll);
    Patch("", "Launcher", "LoadMetadataForAOTAssembly", 0, (void *)Hook_LoadMeta, (void **)&orig_LoadMeta);
    Log(@"install done");
}

__attribute__((constructor)) static void TweakInit() {
    g_lock = [NSLock new];
    NSString *docs = [NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES) firstObject];
    g_dir = [docs stringByAppendingPathComponent:@"skp_dump"];
    NSFileManager *fm = [NSFileManager defaultManager];
    for (NSString *sub in @[@"", @"schema", @"rpc"]) {
        [fm createDirectoryAtPath:[g_dir stringByAppendingPathComponent:sub]
      withIntermediateDirectories:YES attributes:nil error:nil];
    }
    g_log = fopen([[g_dir stringByAppendingPathComponent:@"runtime.log"] fileSystemRepresentation], "a");
    g_rpc = fopen([[g_dir stringByAppendingPathComponent:@"rpc/all.log"] fileSystemRepresentation], "a");
    Log(@"=== skp dump tweak loaded ===");
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        InstallAll();
    });
}
