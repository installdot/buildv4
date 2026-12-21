// NQSHMenu.xm — iOS tweak menu for Nam Quoc Son Ha (co.imba.namquocsonha)
// Target: UnityFramework.framework (IL2CPP), app version 1.23.6211 / build 6211
//
// Features:
//  - Floating draggable "NQ" button toggles a portrait cheat menu (UIKit overlay window).
//  - Currency editor: choose a currency from a list, type an exact value (21 editable currencies in one sheet).
//  - Item/equip/artifact picker from an embedded 346-row ConfigEquipStat catalog with search by name/ID,
//    showing category + rarity; quantity via numeric input.
//  - Grant title/frame/avatar from embedded catalogs (searchable, shows rarity/stats), card grant, main level.
//  - "Save + Upload": touches every DataSyncMeta (bumps version), writes local files, then asks
//    DataSyncManager.SetUserDataToServer to push the modified save to PlayFab/Azure.
//  - Anti-cheat / auto-ban bypass via inline hooks on the client detection + ban entry points.
//
// Requirements: jailbroken iOS (or injected via TrollFools/TrollStore with libsubstrate present),
// THEOS with iPhoneOS SDK, arch arm64. Build: see README_BUILD.md.
// The RVAs below match build 1.23.6211 (UnityFramework thin arm64, file offset == VA).

#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#import <objc/message.h>
// MSHookFunction is provided by CydiaSubstrate/ElleKit (link -lsubstrate).
// Declared manually so the tweak also builds without the substrate headers installed.
extern "C" void MSHookFunction(void* symbol, void* replace, void** result);
#import <dlfcn.h>
#import <mach-o/dyld.h>
#import <mach-o/getsect.h>
#import <time.h>
#import <stdint.h>
#import <string.h>
#import <stdlib.h>

// ---------------------------------------------------------------------------
// RVAs (script.json / IDA) for build 1.23.6211
// ---------------------------------------------------------------------------
#define RVA_ANTICHEAT_REPORTCODE          0x23EBEE8  // AntiCheatManager.ReportCode(CheatCode)
#define RVA_ANTICHEAT_REPORT              0x23ECE38  // AntiCheatManager.Report(Signal)
#define RVA_ANTICHEAT_TRIGGER             0x23ED248  // AntiCheatData.TriggerCheatCode(CheatCode)
#define RVA_ANTICHEAT_CHECK_AUTOBAN       0x23F121C  // AntiCheatData.CheckAutoBan(CheatCode)
#define RVA_ANTICHEAT_CHECK_CURRENCY      0x23EC05C  // AntiCheatChecks.CheckCurrencyModify(...)
#define RVA_LOCALSAVE_VALIDATE_CURRENCY   0x2908630  // LocalSave.ValidateCurrencyModify(...)
#define RVA_BATTLE_CHEAT_TRIGGER          0x23EDC74  // BattleCheatGuard.Trigger(CheatCode)
#define RVA_MONOPOLY_CHEAT_TRIGGER        0x23EF910  // MonopolyCheatGuard.Trigger(CheatCode)
#define RVA_SEASONLOCK_ON_CHEAT           0x23F067C  // SeasonLockGuard.OnCheatDetected(...)
#define RVA_SEASONLOCK_ON_GUARD           0x23EFA80  // SeasonLockGuard.OnGuardSignal(CheatCode)
#define RVA_ANTICHEAT_CHECK_DAMAGE        0x23EBB40  // AntiCheatChecks.CheckDamageDealt
#define RVA_ANTICHEAT_CHECK_HEADSHOT      0x23EBFC4  // AntiCheatChecks.CheckHeadShotRate
#define RVA_PLAYFAB_EXEC_CLOUDSCRIPT      0x2318360
#define RVA_SPECIALPACK_GETLIMITLEFT      0x2344514  // LocalSave.ShopSpecialPackData.GetLimitLeft(this, id)
#define RVA_ANTICHEAT_REPORT_ANALYTICS    0x23ED454  // AntiCheatManager.ReportCodeAnalyticsOnly(CheatCode)  // PlayFabManager.ExecuteCloudScript(this, string name, object params, Action<bool,object> cb)

// ---------------------------------------------------------------------------
// IL2CPP runtime API (exported by UnityFramework, resolved with dlsym)
// ---------------------------------------------------------------------------
typedef struct Il2CppClass Il2CppClass;
typedef struct Il2CppMethod Il2CppMethod;
typedef struct Il2CppField Il2CppField;
typedef struct Il2CppObject Il2CppObject;
typedef struct Il2CppString Il2CppString;
typedef struct Il2CppImage Il2CppImage;
typedef struct Il2CppAssembly Il2CppAssembly;
typedef struct Il2CppDomain Il2CppDomain;
typedef struct Il2CppType Il2CppType;
typedef struct Il2CppArray Il2CppArray;

static Il2CppDomain* (*il2cpp_domain_get)(void);
static const Il2CppAssembly** (*il2cpp_domain_get_assemblies)(Il2CppDomain*, size_t*);
static Il2CppImage* (*il2cpp_assembly_get_image)(const Il2CppAssembly*);
static Il2CppClass* (*il2cpp_class_from_name)(Il2CppImage*, const char*, const char*);
static Il2CppMethod* (*il2cpp_class_get_method_from_name)(Il2CppClass*, const char*, int);
static Il2CppObject* (*il2cpp_runtime_invoke)(const Il2CppMethod*, void*, void**, Il2CppObject**);
static Il2CppString* (*il2cpp_string_new)(const char*);
static void* (*il2cpp_object_unbox)(Il2CppObject*);
static Il2CppField* (*il2cpp_class_get_field_from_name)(Il2CppClass*, const char*);
static Il2CppObject* (*il2cpp_field_get_value_object)(Il2CppField*, Il2CppObject*);
static void (*il2cpp_field_get_value)(Il2CppObject*, Il2CppField*, void*);
static Il2CppClass* (*il2cpp_object_get_class)(Il2CppObject*);
static Il2CppType* (*il2cpp_class_get_type)(Il2CppClass*);
static Il2CppObject* (*il2cpp_type_get_object)(const Il2CppType*);
static uint16_t* (*il2cpp_string_chars)(Il2CppString*);
static int32_t (*il2cpp_string_length)(Il2CppString*);
static const char* (*il2cpp_class_get_name)(Il2CppClass*);
static const char* (*il2cpp_image_get_name)(Il2CppImage*);
static Il2CppClass* (*il2cpp_class_get_parent)(Il2CppClass*);
static const Il2CppType* (*il2cpp_method_get_param)(const Il2CppMethod*, uint32_t);
static uint32_t (*il2cpp_method_get_param_count)(const Il2CppMethod*);
static char* (*il2cpp_type_get_name)(const Il2CppType*);
static uint32_t (*il2cpp_array_length)(Il2CppArray*);
static void* (*il2cpp_class_get_methods)(Il2CppClass*, void**);
static void (*il2cpp_field_set_value)(Il2CppObject*, Il2CppField*, void*);
static Il2CppArray* (*il2cpp_array_new)(Il2CppClass*, size_t);
static Il2CppClass* (*il2cpp_class_get_element_class)(Il2CppClass*);
static Il2CppObject* (*il2cpp_object_new)(Il2CppClass*);
static size_t (*il2cpp_image_get_class_count)(const Il2CppImage*);
static Il2CppClass* (*il2cpp_image_get_class)(const Il2CppImage*, size_t);
static const char* (*il2cpp_class_get_namespace)(Il2CppClass*);

static uintptr_t gUnityBase = 0;
static Il2CppImage* gAssemblyImage = NULL;
static Il2CppImage* gCoreImage = NULL;

#define LOG(fmt, ...) NSLog((@"[NQSH] " fmt), ##__VA_ARGS__)

// Collect debug/error lines and copy them to clipboard automatically on failure.
static NSMutableString* gNQSHDebugLog = nil;
static void nqsh_log_line(NSString* line) {
    if (!line) return;
    if (!gNQSHDebugLog) gNQSHDebugLog = [[NSMutableString alloc] init];
    [gNQSHDebugLog appendFormat:@"%@\n", line];
    LOG(@"[DBG] %@", line);
}
static void nqsh_copy_debug_to_clipboard(NSString* reason) {
    NSString* text = gNQSHDebugLog ?: @"";
    if (reason) text = [NSString stringWithFormat:@"=== NQSH %@ ===\n%@", reason, text];
    dispatch_async(dispatch_get_main_queue(), ^{
        UIPasteboard* pb = [UIPasteboard generalPasteboard];
        pb.string = text;
        LOG(@"copied %lu chars to clipboard", (unsigned long)text.length);
    });
}
#define ERRLOG(fmt, ...) do { NSString* _s = [NSString stringWithFormat:(fmt), ##__VA_ARGS__]; nqsh_log_line(_s); } while(0)

// dlsym() returns void*; under Objective-C++ assigning void* to a function pointer is an error.
// Cast explicitly to the exact function-pointer type of the destination variable.
#if defined(__cplusplus)
#define DLSYM_FN(fn) (fn = reinterpret_cast<decltype(fn)>(dlsym(RTLD_DEFAULT, #fn)))
#else
#define DLSYM_FN(fn) (fn = (__typeof__(fn))dlsym(RTLD_DEFAULT, #fn))
#endif

static void resolve_il2cpp(void) {
    if (il2cpp_domain_get) return;
    DLSYM_FN(il2cpp_domain_get);
    DLSYM_FN(il2cpp_domain_get_assemblies);
    DLSYM_FN(il2cpp_assembly_get_image);
    DLSYM_FN(il2cpp_class_from_name);
    DLSYM_FN(il2cpp_class_get_method_from_name);
    DLSYM_FN(il2cpp_runtime_invoke);
    DLSYM_FN(il2cpp_string_new);
    DLSYM_FN(il2cpp_object_unbox);
    DLSYM_FN(il2cpp_class_get_field_from_name);
    DLSYM_FN(il2cpp_field_get_value_object);
    DLSYM_FN(il2cpp_field_get_value);
    DLSYM_FN(il2cpp_object_get_class);
    DLSYM_FN(il2cpp_class_get_type);
    DLSYM_FN(il2cpp_type_get_object);
    DLSYM_FN(il2cpp_string_chars);
    DLSYM_FN(il2cpp_string_length);
    DLSYM_FN(il2cpp_class_get_name);
    DLSYM_FN(il2cpp_image_get_name);
    DLSYM_FN(il2cpp_class_get_parent);
    DLSYM_FN(il2cpp_method_get_param);
    DLSYM_FN(il2cpp_method_get_param_count);
    DLSYM_FN(il2cpp_type_get_name);
    DLSYM_FN(il2cpp_array_length);
    DLSYM_FN(il2cpp_class_get_methods);
    DLSYM_FN(il2cpp_field_set_value);
    DLSYM_FN(il2cpp_array_new);
    DLSYM_FN(il2cpp_class_get_element_class);
    DLSYM_FN(il2cpp_object_new);
    DLSYM_FN(il2cpp_image_get_class_count);
    DLSYM_FN(il2cpp_image_get_class);
    DLSYM_FN(il2cpp_class_get_namespace);
    LOG(@"il2cpp API resolved: domain_get=%p klass_from_name=%p runtime_invoke=%p",
        il2cpp_domain_get, il2cpp_class_from_name, il2cpp_runtime_invoke);
}

static void ensure_images(void) {
    if (gAssemblyImage) return;
    if (!il2cpp_domain_get) resolve_il2cpp();
    Il2CppDomain* dom = il2cpp_domain_get();
    size_t n = 0;
    const Il2CppAssembly** asms = il2cpp_domain_get_assemblies(dom, &n);
    for (size_t i = 0; i < n; i++) {
        Il2CppImage* img = il2cpp_assembly_get_image(asms[i]);
        const char* nm = il2cpp_image_get_name(img);
        if (!nm) continue;
        if (strcmp(nm, "Assembly-CSharp.dll") == 0) gAssemblyImage = img;
        if (strcmp(nm, "UnityEngine.CoreModule.dll") == 0) gCoreImage = img;
    }
    if (!gCoreImage) gCoreImage = gAssemblyImage; // best effort
    LOG(@"images: Assembly-CSharp=%p CoreModule=%p (assemblies=%zu)", gAssemblyImage, gCoreImage, n);
}

static Il2CppClass* find_class(const char* ns, const char* name) {
    ensure_images();
    if (!gAssemblyImage) return NULL;
    return il2cpp_class_from_name(gAssemblyImage, ns, name);
}

// Find a class across all loaded images (for engine classes whose module we don't know).
static Il2CppClass* find_class_any(const char* ns, const char* name) {
    if (!il2cpp_domain_get) resolve_il2cpp();
    Il2CppDomain* dom = il2cpp_domain_get();
    size_t n = 0;
    const Il2CppAssembly** asms = il2cpp_domain_get_assemblies(dom, &n);
    for (size_t i = 0; i < n; i++) {
        Il2CppImage* img = il2cpp_assembly_get_image(asms[i]);
        Il2CppClass* k = il2cpp_class_from_name(img, ns, name);
        if (k) return k;
    }
    return NULL;
}


static const char* (*il2cpp_method_get_name)(const Il2CppMethod*);
static Il2CppMethod* find_method_typed(Il2CppClass* klass, const char* name, int argc, const char* paramContains) {
    if (!klass) return NULL;
    if (!paramContains) return il2cpp_class_get_method_from_name(klass, name, argc);
    if (!il2cpp_method_get_name) DLSYM_FN(il2cpp_method_get_name);
    void* iter = NULL;
    Il2CppMethod* m;
    while ((m = (Il2CppMethod*)il2cpp_class_get_methods(klass, &iter))) {
        const char* mn = il2cpp_method_get_name(m);
        if (!mn || strcmp(mn, name) != 0) continue;
        if ((int)il2cpp_method_get_param_count(m) != argc) continue;
        if (paramContains && argc > 0) {
            const Il2CppType* pt = il2cpp_method_get_param(m, 0);
            char* tn = il2cpp_type_get_name(pt);
            BOOL ok = (tn && strstr(tn, paramContains) != NULL);
            if (!ok) continue;
        }
        return m;
    }
    return NULL;
}

static NSString* nsstr(Il2CppString* s) {
    if (!s || !il2cpp_string_length || !il2cpp_string_chars) return nil;
    int32_t len = il2cpp_string_length(s);
    if (len <= 0) return @"";
    if (len > 4096) { ERRLOG(@"nsstr: suspicious length %d for %p", len, s); return @""; }
    uint16_t* ch = il2cpp_string_chars(s);
    if (!ch) return @"";
    return [[NSString alloc] initWithCharacters:(const unichar*)ch length:(NSUInteger)len];
}

static Il2CppString* istr(NSString* s) {
    if (!s) return NULL;
    return il2cpp_string_new(s.UTF8String);
}

// Called on main thread only.
static Il2CppObject* call_method(Il2CppObject* self, Il2CppClass* klass, const char* name, int argc, void** args, const char* paramContains) {
    Il2CppMethod* m = find_method_typed(klass, name, argc, paramContains);
    if (!m) { LOG(@"method not found: %s/%d", name, argc); return NULL; }
    Il2CppObject* exc = NULL;
    Il2CppObject* r = il2cpp_runtime_invoke(m, self, args, &exc);
    if (exc) {
        LOG(@"exception invoking %s", name);
        return NULL;
    }
    return r;
}

// ---------------------------------------------------------------------------
// Anti-cheat hooks
// ---------------------------------------------------------------------------
static void (*orig_reportCode)(int);
static void (*orig_reportAnalytics)(int);
static void (*orig_report)(int);
static void (*orig_trigger)(void*, int);
static void (*orig_checkAutoBan)(void*, int);
static bool (*orig_checkCurrency)(int, int64_t, int64_t, int);
static bool (*orig_validateCurrency)(void*, int64_t, int, int64_t, int, void*, void*);
static void (*orig_battleTrigger)(int);
static void (*orig_monopolyTrigger)(int);
static void (*orig_seasonOnCheat)(void*, int, int, int);
static void (*orig_seasonOnGuard)(void*, int);
static void (*orig_checkDamage)(void*, void*, int64_t);
static void (*orig_checkHeadshot)(float);
static void (*orig_execCloudScript)(void*, void*, void*, void*);
static int (*orig_getLimitLeft)(void*, int);
static int h_getLimitLeft(void* self, int id);

static void h_reportCode(int code) {
    LOG(@"anti-cheat ReportCode(%d) blocked", code);
}
static void h_reportAnalytics(int code) {
    LOG(@"anti-cheat ReportCodeAnalyticsOnly(%d) blocked", code);
}
static void h_report(int signal) {
    LOG(@"anti-cheat Report(%d) blocked", signal);
}
static void h_trigger(void* self, int code) {
    LOG(@"anti-cheat TriggerCheatCode(%d) blocked", code);
}
static void h_checkAutoBan(void* self, int code) {
    LOG(@"anti-cheat CheckAutoBan(%d) blocked", code);
}
static bool h_checkCurrency(int type, int64_t amount, int64_t balance, int code) {
    return true;
}
static bool h_validateCurrency(void* self, int64_t amount, int type, int64_t balance, int code, void* name, void* ctx) {
    return true;
}
static void h_battleTrigger(int code) {
    LOG(@"anti-cheat BattleCheatGuard.Trigger(%d) blocked", code);
}
static void h_monopolyTrigger(int code) {
    LOG(@"anti-cheat MonopolyCheatGuard.Trigger(%d) blocked", code);
}
static void h_seasonOnCheat(void* self, int feature, int signal, int code) {
    LOG(@"anti-cheat SeasonLockGuard.OnCheatDetected blocked");
}
static void h_seasonOnGuard(void* self, int code) {
    LOG(@"anti-cheat SeasonLockGuard.OnGuardSignal blocked");
}
static void h_checkDamage(void* source, void* target, int64_t dmg) {}
static void h_checkHeadshot(float rate) {}
static void h_execCloudScript(void* self, void* nameStr, void* params, void* callback) {
    if (nameStr && il2cpp_string_chars && il2cpp_string_length) {
        Il2CppString* s = (Il2CppString*)nameStr;
        int32_t len = il2cpp_string_length(s);
        uint16_t* ch = il2cpp_string_chars(s);
        NSString* nm = [[NSString alloc] initWithCharacters:(const unichar*)ch length:(NSUInteger)len];
        if ([nm isEqualToString:@"BanAccountSelf"]) {
            LOG(@"ExecuteCloudScript(BanAccountSelf) blocked");
            return;
        }
    }
    if (orig_execCloudScript) orig_execCloudScript(self, nameStr, params, callback);
}

static void hook_anticheat(void) {
    void* reportCode = (void*)(gUnityBase + RVA_ANTICHEAT_REPORTCODE);
    void* report = (void*)(gUnityBase + RVA_ANTICHEAT_REPORT);
    void* trigger = (void*)(gUnityBase + RVA_ANTICHEAT_TRIGGER);
    void* checkAutoBan = (void*)(gUnityBase + RVA_ANTICHEAT_CHECK_AUTOBAN);
    void* checkCurrency = (void*)(gUnityBase + RVA_ANTICHEAT_CHECK_CURRENCY);
    void* validateCurrency = (void*)(gUnityBase + RVA_LOCALSAVE_VALIDATE_CURRENCY);
    void* battleTrigger = (void*)(gUnityBase + RVA_BATTLE_CHEAT_TRIGGER);
    void* monopolyTrigger = (void*)(gUnityBase + RVA_MONOPOLY_CHEAT_TRIGGER);
    void* seasonOnCheat = (void*)(gUnityBase + RVA_SEASONLOCK_ON_CHEAT);
    void* seasonOnGuard = (void*)(gUnityBase + RVA_SEASONLOCK_ON_GUARD);
    void* checkDamage = (void*)(gUnityBase + RVA_ANTICHEAT_CHECK_DAMAGE);
    void* checkHeadshot = (void*)(gUnityBase + RVA_ANTICHEAT_CHECK_HEADSHOT);
    void* execCloudScript = (void*)(gUnityBase + RVA_PLAYFAB_EXEC_CLOUDSCRIPT);
    void* reportAnalytics = (void*)(gUnityBase + RVA_ANTICHEAT_REPORT_ANALYTICS);

    MSHookFunction(reportCode, (void*)h_reportCode, (void**)&orig_reportCode);
    MSHookFunction(reportAnalytics, (void*)h_reportAnalytics, (void**)&orig_reportAnalytics);
    MSHookFunction(report, (void*)h_report, (void**)&orig_report);
    MSHookFunction(trigger, (void*)h_trigger, (void**)&orig_trigger);
    MSHookFunction(checkAutoBan, (void*)h_checkAutoBan, (void**)&orig_checkAutoBan);
    MSHookFunction(checkCurrency, (void*)h_checkCurrency, (void**)&orig_checkCurrency);
    MSHookFunction(validateCurrency, (void*)h_validateCurrency, (void**)&orig_validateCurrency);
    MSHookFunction(battleTrigger, (void*)h_battleTrigger, (void**)&orig_battleTrigger);
    MSHookFunction(monopolyTrigger, (void*)h_monopolyTrigger, (void**)&orig_monopolyTrigger);
    MSHookFunction(seasonOnCheat, (void*)h_seasonOnCheat, (void**)&orig_seasonOnCheat);
    MSHookFunction(seasonOnGuard, (void*)h_seasonOnGuard, (void**)&orig_seasonOnGuard);
    MSHookFunction(checkDamage, (void*)h_checkDamage, (void**)&orig_checkDamage);
    MSHookFunction(checkHeadshot, (void*)h_checkHeadshot, (void**)&orig_checkHeadshot);
    MSHookFunction(execCloudScript, (void*)h_execCloudScript, (void**)&orig_execCloudScript);
    if (gUnityBase) MSHookFunction((void*)(gUnityBase + RVA_SPECIALPACK_GETLIMITLEFT), (void*)h_getLimitLeft, (void**)&orig_getLimitLeft);
    LOG(@"anti-cheat hooks installed (13)");
}

// ---------------------------------------------------------------------------
// IL2CPP game bridge helpers
// ---------------------------------------------------------------------------
static Il2CppClass* gLocalSaveClass;
static Il2CppClass* gDropModelClass;
static Il2CppClass* gJsonConvertClass;
static Il2CppClass* gObjectClass;
static Il2CppClass* gResourcesClass;

static void ensure_game_classes(void) {
    ensure_images();
    if (!gLocalSaveClass) gLocalSaveClass = il2cpp_class_from_name(gAssemblyImage, "", "LocalSave");
    if (!gDropModelClass) gDropModelClass = il2cpp_class_from_name(gAssemblyImage, "TableTool", "DropModel");
    if (!gJsonConvertClass) gJsonConvertClass = il2cpp_class_from_name(gAssemblyImage, "Newtonsoft.Json", "JsonConvert");
    if (!gObjectClass) gObjectClass = find_class_any("UnityEngine", "Object");
    if (!gResourcesClass) gResourcesClass = find_class_any("UnityEngine", "Resources");
    LOG(@"classes: LocalSave=%p DropModel=%p JsonConvert=%p Object=%p Resources=%p",
        gLocalSaveClass, gDropModelClass, gJsonConvertClass, gObjectClass, gResourcesClass);
}

static Il2CppObject* getsave(void) {
    ensure_game_classes();
    if (!gLocalSaveClass) return NULL;
    return call_method(NULL, gLocalSaveClass, "get_Instance", 0, NULL, NULL);
}

static int64_t call_i64(Il2CppObject* self, Il2CppClass* klass, const char* name, int argc, void** args) {
    Il2CppObject* r = call_method(self, klass, name, argc, args, NULL);
    if (!r) return 0;
    return *(int64_t*)il2cpp_object_unbox(r);
}
static int32_t call_i32(Il2CppObject* self, Il2CppClass* klass, const char* name, int argc, void** args) {
    Il2CppObject* r = call_method(self, klass, name, argc, args, NULL);
    if (!r) return 0;
    return *(int32_t*)il2cpp_object_unbox(r);
}
// --- currency getters -------------------------------------------------------
static int64_t get_currency(Il2CppObject* save, NSString* getterName, BOOL isLong) {
    if (!save || !gLocalSaveClass) return 0;
    const char* n = getterName.UTF8String;
    if (isLong) return call_i64(save, gLocalSaveClass, n, 0, NULL);
    return (int64_t)call_i32(save, gLocalSaveClass, n, 0, NULL);
}

// Set absolute currency: compute delta from current and call the Modify_ method.
// kind codes identify method signatures.
typedef enum {
    CK_GOLD_LONG,      // Modify_Gold(long, ModifyCurrencyType, bool, ResourceItem, ResourceItemType)
    CK_DIAMOND_LONG,   // Modify_Diamond(...)
    CK_KEY_LONG,       // Modify_Key(long, bool over, ResourceItem, ResourceItemType)
    CK_TOWER_INT,      // Modify_TowerTicket(int, bool over)
    CK_LUCKY_INT,      // Modify_LuckyWheelTicket(int, string)
    CK_PVP_INT,        // Modify_PvPTicket(int, ModifyCurrencyType, ResourceItem, ResourceItemType)
    CK_IVORY_LONG,     // Modify_Ivory(long, ModifyCurrencyType, bool,...)
    CK_GLORY_LONG,     // Modify_GlorySeal(long, ModifyCurrencyType, bool,...)
    CK_JADE_INT,       // Modify_JadeToken(int, ModifyCurrencyType, ResourceItem, ResourceItemType)
    CK_ISLAND_INT,     // Modify_IslandPickaxe(...)
    CK_WATERMELON_INT, // Modify_Watermelon(...)
    CK_XMASBELL_INT,   // Modify_XmasBell(...)
    CK_XMASSnow_INT,   // Modify_XmasSnowflake(...)
    CK_QUICK_INT,      // Modify_QuickBattleAttemps(int, bool over)
} CurrencyKind;

static BOOL set_currency_abs(Il2CppObject* save, CurrencyKind kind, int64_t target, NSString* label) {
    if (!save || !gLocalSaveClass) return NO;
    // current value
    int64_t cur = 0;
    switch (kind) {
        case CK_GOLD_LONG: cur = get_currency(save, @"GetGold", YES); break;
        case CK_DIAMOND_LONG: cur = get_currency(save, @"GetDiamond", YES); break;
        case CK_KEY_LONG: cur = get_currency(save, @"GetKey", NO); break;
        case CK_TOWER_INT: cur = get_currency(save, @"GetTowerTicket", NO); break;
        case CK_LUCKY_INT: cur = get_currency(save, @"GetLuckyWheelTicket", NO); break;
        case CK_PVP_INT: cur = get_currency(save, @"GetPvPTicket", NO); break;
        case CK_IVORY_LONG: cur = get_currency(save, @"GetIvory", YES); break;
        case CK_GLORY_LONG: cur = get_currency(save, @"GetGlorySeal", YES); break;
        case CK_JADE_INT: cur = get_currency(save, @"GetJadeToken", NO); break;
        case CK_ISLAND_INT: cur = get_currency(save, @"GetIslandPickaxe", NO); break;
        case CK_WATERMELON_INT: cur = get_currency(save, @"GetWatermelon", NO); break;
        case CK_XMASBELL_INT: cur = get_currency(save, @"GetXmasBell", NO); break;
        case CK_XMASSnow_INT: cur = get_currency(save, @"GetXmasSnowflake", NO); break;
        case CK_QUICK_INT: cur = get_currency(save, @"GetQuickBattleAttemps", NO); break;
    }
    int64_t delta = target - cur;
    if (delta == 0) { LOG(@"%@ unchanged (%lld)", label, target); return YES; }

    // Legit path first: LocalSave.UserInfo_SetGold / UserInfo_SetDiamond / UserInfo_SetKey
    // (direct save update + fires the game's currency update event, no Modify_* ledger/anti-cheat path).
    if (kind == CK_GOLD_LONG || kind == CK_DIAMOND_LONG || kind == CK_KEY_LONG) {
        int32_t v32 = (target > 2147483647LL) ? 2147483647 : (target < 0 ? 0 : (int32_t)target);
        const char* setter = (kind == CK_GOLD_LONG) ? "UserInfo_SetGold" : (kind == CK_DIAMOND_LONG) ? "UserInfo_SetDiamond" : "UserInfo_SetKey";
        Il2CppMethod* um = il2cpp_class_get_method_from_name(gLocalSaveClass, setter, 1);
        if (um) {
            void* ua[1] = { &v32 };
            Il2CppObject* uexc = NULL;
            il2cpp_runtime_invoke(um, save, ua, &uexc);
            if (!uexc) { LOG(@"%@ set via %s: %lld -> %d", label, setter, cur, v32); return YES; }
            ERRLOG(@"%s exc=%p, fallback Modify_*", setter, uexc);
        }
    }

    int32_t earn = 1; // ModifyCurrencyType.eEarn
    uint8_t one = 1;
    int32_t zero = 0;
    void* nul = NULL;
    void* args[5];
    switch (kind) {
        case CK_GOLD_LONG:
            args[0] = &delta; args[1] = &earn; args[2] = &one; args[3] = &nul; args[4] = &zero;
            call_method(save, gLocalSaveClass, "Modify_Gold", 5, args, NULL);
            break;
        case CK_DIAMOND_LONG:
            args[0] = &delta; args[1] = &earn; args[2] = &one; args[3] = &nul; args[4] = &zero;
            call_method(save, gLocalSaveClass, "Modify_Diamond", 5, args, NULL);
            break;
        case CK_KEY_LONG:
            args[0] = &delta; args[1] = &one; args[2] = &nul; args[3] = &zero;
            call_method(save, gLocalSaveClass, "Modify_Key", 4, args, NULL);
            break;
        case CK_TOWER_INT: {
            int32_t d32 = (int32_t)delta;
            args[0] = &d32; args[1] = &one;
            call_method(save, gLocalSaveClass, "Modify_TowerTicket", 2, args, NULL);
            break; }
        case CK_LUCKY_INT: {
            int32_t d32 = (int32_t)delta;
            Il2CppString* empty = istr(@"");
            args[0] = &d32; args[1] = &empty;
            call_method(save, gLocalSaveClass, "Modify_LuckyWheelTicket", 2, args, NULL);
            break; }
        case CK_PVP_INT: {
            int32_t d32 = (int32_t)delta;
            args[0] = &d32; args[1] = &earn; args[2] = &nul; args[3] = &zero;
            call_method(save, gLocalSaveClass, "Modify_PvPTicket", 4, args, NULL);
            break; }
        case CK_IVORY_LONG:
            args[0] = &delta; args[1] = &earn; args[2] = &one; args[3] = &nul; args[4] = &zero;
            call_method(save, gLocalSaveClass, "Modify_Ivory", 5, args, NULL);
            break;
        case CK_GLORY_LONG:
            args[0] = &delta; args[1] = &earn; args[2] = &one; args[3] = &nul; args[4] = &zero;
            call_method(save, gLocalSaveClass, "Modify_GlorySeal", 5, args, NULL);
            break;
        case CK_JADE_INT: {
            int32_t d32 = (int32_t)delta;
            args[0] = &d32; args[1] = &earn; args[2] = &nul; args[3] = &zero;
            call_method(save, gLocalSaveClass, "Modify_JadeToken", 4, args, NULL);
            break; }
        case CK_ISLAND_INT: {
            int32_t d32 = (int32_t)delta;
            args[0] = &d32; args[1] = &earn; args[2] = &nul; args[3] = &zero;
            call_method(save, gLocalSaveClass, "Modify_IslandPickaxe", 4, args, NULL);
            break; }
        case CK_WATERMELON_INT: {
            int32_t d32 = (int32_t)delta;
            args[0] = &d32; args[1] = &earn; args[2] = &nul; args[3] = &zero;
            call_method(save, gLocalSaveClass, "Modify_Watermelon", 4, args, NULL);
            break; }
        case CK_XMASBELL_INT: {
            int32_t d32 = (int32_t)delta;
            args[0] = &d32; args[1] = &earn; args[2] = &nul; args[3] = &zero;
            call_method(save, gLocalSaveClass, "Modify_XmasBell", 4, args, NULL);
            break; }
        case CK_XMASSnow_INT: {
            int32_t d32 = (int32_t)delta;
            args[0] = &d32; args[1] = &earn; args[2] = &nul; args[3] = &zero;
            call_method(save, gLocalSaveClass, "Modify_XmasSnowflake", 4, args, NULL);
            break; }
        case CK_QUICK_INT: {
            int32_t d32 = (int32_t)delta;
            args[0] = &d32; args[1] = &one;
            call_method(save, gLocalSaveClass, "Modify_QuickBattleAttemps", 2, args, NULL);
            break; }
    }
    LOG(@"%@ set %lld -> %lld (delta %lld)", label, cur, target, delta);
    return YES;
}

// --- items / grants ---------------------------------------------------------

// Add item/equip/gem DIRECTLY to player inventory.
// Official game flow: LocalSave.AddProp(DropModel.DropData item) -> creates EquipOne and calls EquipData.AddEquipInternal(one, source=0).
// Buy item like the shop: price = 1 gold (Bạc) for the whole quantity being added.
static Il2CppObject* get_special_pack_record(int recId) {
    ensure_game_classes();
    Il2CppClass* cm = find_class("", "ConfigManager");
    if (!cm) { ERRLOG(@"ConfigManager class not found"); return NULL; }
    Il2CppObject* inst = NULL;
    // ConfigManager : Singleton<ConfigManager>. Call the game's own generic get_Instance directly:
    // metadata usage slot 0x6EC9F90 holds MethodInfo* for Singleton<ConfigManager>.get_Instance (used by ShopSpecialPackData.GetLimitLeft).
    // Function RVA 0x38CBA78 = Singleton<object>$$get_Instance (shared generic impl).
    if (gUnityBase) {
        void** slot = (void**)(gUnityBase + 0x6EC9F90);
        // Resolve the metadata usage slot first (encoded 0xc004061b until initialized; the game does this lazily).
        if (((uintptr_t)*slot & 1ULL) != 0) {
            typedef void (*InitUsageFn)(void**);
            InitUsageFn initUsage = (InitUsageFn)(gUnityBase + 0xE2525C);
            initUsage(slot);
            ERRLOG(@"metadata usage slot resolved: %p -> %p", slot, *slot);
        }
        void* methodInfo = *slot;
        if (methodInfo) {
            typedef Il2CppObject* (*GetInstFn)(const void*);
            GetInstFn fn = (GetInstFn)(gUnityBase + 0x38CBA78);
            inst = fn(methodInfo);
            ERRLOG(@"ConfigManager via Singleton slot: %p (methodInfo %p)", inst, methodInfo);
        } else {
            ERRLOG(@"Singleton<ConfigManager> methodInfo slot null");
        }
    }
    if (!inst) {
        Il2CppMethod* instM = il2cpp_class_get_method_from_name(cm, "get_Instance", 0);
        if (instM) { Il2CppObject* exc0 = NULL; inst = il2cpp_runtime_invoke(instM, NULL, NULL, &exc0); }
    }
    if (!inst) { ERRLOG(@"ConfigManager instance null"); return NULL; }
    Il2CppClass* instCls = il2cpp_object_get_class(inst);
    Il2CppField* f = il2cpp_class_get_field_from_name(instCls, "configTDShopSpecialPack");
    if (!f) { ERRLOG(@"configTDShopSpecialPack field not found"); return NULL; }
    Il2CppObject* table = il2cpp_field_get_value_object(f, inst);
    if (!table) { ERRLOG(@"configTDShopSpecialPack table null"); return NULL; }
    Il2CppClass* tcls = il2cpp_object_get_class(table);
    int32_t id = recId; void* a[1] = { &id };
    Il2CppMethod* getM = il2cpp_class_get_method_from_name(tcls, "GetConfigByID", 1);
    if (!getM) { ERRLOG(@"ConfigTDShopSpecialPack.GetConfigByID not found"); return NULL; }
    Il2CppObject* exc = NULL;
    Il2CppObject* rec = il2cpp_runtime_invoke(getM, table, a, &exc);
    if (!rec) {
        // Fallback: Records list _items[0]
        Il2CppMethod* recM = il2cpp_class_get_method_from_name(tcls, "get_Records", 0);
        Il2CppObject* list = recM ? il2cpp_runtime_invoke(recM, table, NULL, &exc) : NULL;
        if (list) {
            void* itemsArr = *(void**)((uint8_t*)list + 0x10);
            int32_t sz = *(int32_t*)((uint8_t*)list + 0x18);
            if (itemsArr && sz > 0) {
                void* vec = *(void**)((uint8_t*)itemsArr + 0x20);
                rec = *(Il2CppObject**)((uint8_t*)vec); // [0]
            }
        }
    }
    LOG(@"special pack record(%d) = %p", recId, rec);
    return rec;
}


static void ensure_special_pack_data_ready(void) {
    Il2CppObject* save = getsave();
    if (!save || !gLocalSaveClass) return;
    Il2CppField* df = il2cpp_class_get_field_from_name(gLocalSaveClass, "mShopSpecialPackData");
    if (!df) { ERRLOG(@"mShopSpecialPackData field not found"); return; }
    Il2CppObject* pd = il2cpp_field_get_value_object(df, save);
    if (!pd) { ERRLOG(@"ShopSpecialPackData null"); return; }
    Il2CppClass* pcls = il2cpp_object_get_class(pd);
    const char* tsNames[3] = { "TimestampReset_Daily", "TimestampReset_Weekly", "TimestampReset_Monthly" };
    const char* mNames[3] = { "ResetDaily", "ResetWeekly", "ResetMonthly" };
    int64_t zero = 0;
    for (int i = 0; i < 3; i++) {
        Il2CppField* tf = il2cpp_class_get_field_from_name(pcls, tsNames[i]);
        if (tf) il2cpp_field_set_value(pd, tf, &zero);
        Il2CppMethod* rm = il2cpp_class_get_method_from_name(pcls, mNames[i], 0);
        if (rm) { Il2CppObject* exc = NULL; il2cpp_runtime_invoke(rm, pd, NULL, &exc); if (exc) ERRLOG(@"%s exc=%p", mNames[i], exc); }
    }
    ERRLOG(@"ShopSpecialPackData dicts reset (limits refreshed, dictionaries non-null)");
}

static BOOL patch_shop_config(int rewardType, int rewardId, int count) {
    if (rewardId <= 0) return NO;
    // TDShopSpecialPackItem.UpdateView renders RewardString through DropModel + PropOneEquip.
    // Only currency (1) and ConfigEquipStat (3) drops are safe here; other PropTypes (avatar/frame/title/card/hero)
    // make the daily special-pack page throw a NullReference while building the item view.
    if (rewardType != 1 && rewardType != 3) {
        ERRLOG(@"patch_shop_config: unsupported rewardType=%d (only 1=currency, 3=item/equip/gem)", rewardType);
        return NO;
    }
    ensure_game_classes();
    int cnt = count > 0 ? count : 1;
    Il2CppObject* rec = get_special_pack_record(1);
    if (!rec) { ERRLOG(@"special pack record 1 not found"); nqsh_copy_debug_to_clipboard(@"special pack missing"); return NO; }
    ensure_special_pack_data_ready();
    Il2CppClass* rcls = il2cpp_object_get_class(rec);
    const char* rcn = il2cpp_class_get_name(rcls);
    if (!rcn || strstr(rcn, "ConfigTDShopSpecialPackRecord") == NULL) {
        ERRLOG(@"patch_shop_config: unexpected record class %s at %p", rcn ? rcn : "(null)", rec);
        return NO;
    }
    int32_t purchaseType = 3, limit = 999, price = 1;
    Il2CppField* fpt = il2cpp_class_get_field_from_name(rcls, "PurchaseType");
    Il2CppField* flim = il2cpp_class_get_field_from_name(rcls, "Limit");
    Il2CppField* fpri = il2cpp_class_get_field_from_name(rcls, "Price");
    if (fpt) il2cpp_field_set_value(rec, fpt, &purchaseType);
    if (flim) il2cpp_field_set_value(rec, flim, &limit);
    if (fpri) il2cpp_field_set_value(rec, fpri, &price);
    NSString* reward = [NSString stringWithFormat:@"%d,%d,%d", rewardType, rewardId, cnt];
    Il2CppString* rs = istr(reward);
    Il2CppField* rf = il2cpp_class_get_field_from_name(rcls, "RewardString");
    if (rf) {
        Il2CppObject* old = il2cpp_field_get_value_object(rf, rec);
        ERRLOG(@"old RewardString=%@ -> new=%@ (rec=%p)", old ? nsstr((Il2CppString*)old) : @"(null)", reward, rec);
        if (rs) il2cpp_field_set_value(rec, rf, rs);
    } else ERRLOG(@"RewardString field not found");
    // Read back to verify
    int32_t rbPT = 0, rbLimit = 0, rbPrice = 0;
    if (fpt) il2cpp_field_get_value(rec, fpt, &rbPT);
    if (flim) il2cpp_field_get_value(rec, flim, &rbLimit);
    if (fpri) il2cpp_field_get_value(rec, fpri, &rbPrice);
    Il2CppObject* rbStr = rf ? il2cpp_field_get_value_object(rf, rec) : NULL;
    ERRLOG(@"PATCH SHOP CONFIG: rec=%p cls=%s PurchaseType=%d Limit=%d Price=%d RewardString=%@ (want %@)",
           rec, il2cpp_class_get_name(rcls), rbPT, rbLimit, rbPrice,
           rbStr ? nsstr((Il2CppString*)rbStr) : @"(null)", reward);
    LOG(@"shop config patched: RewardString=%@", reward);
    return YES;
}

static BOOL gAutoResetBought = YES;
static int h_getLimitLeft(void* self, int id) {
    if (gAutoResetBought) {
        Il2CppObject* rec = get_special_pack_record(id);
        if (rec) {
            Il2CppClass* rcls = il2cpp_object_get_class(rec);
            Il2CppField* flim = il2cpp_class_get_field_from_name(rcls, "Limit");
            int32_t lim = 0;
            if (flim) il2cpp_field_get_value(rec, flim, &lim);
            if (lim > 0) return lim; // show/allow full limit => purchased count effectively auto-reset
        }
    }
    return orig_getLimitLeft ? orig_getLimitLeft(self, id) : 0;
}

// --- Jump stage / clear all stages -----------------------------------------
static Il2CppObject* get_local_chapterdata(void) {
    Il2CppObject* save = getsave();
    if (!save) return NULL;
    Il2CppField* f = il2cpp_class_get_field_from_name(gLocalSaveClass, "mChapter");
    if (!f) return NULL;
    return il2cpp_field_get_value_object(f, save);
}
static BOOL cheat_complete_all_stages(void) {
    Il2CppObject* ch = get_local_chapterdata();
    if (!ch) { ERRLOG(@"mChapter null"); return NO; }
    Il2CppClass* cc = il2cpp_object_get_class(ch);
    Il2CppMethod* m = il2cpp_class_get_method_from_name(cc, "CheatCompleteAll", 0);
    if (!m) { ERRLOG(@"CheatCompleteAll not found"); return NO; }
    Il2CppObject* exc = NULL;
    il2cpp_runtime_invoke(m, ch, NULL, &exc);
    ERRLOG(@"TDChapterData.CheatCompleteAll exc=%p", exc);
    return exc == NULL;
}
static BOOL jump_to_chapter(int targetChapter) {
    if (targetChapter <= 0) return NO;
    Il2CppObject* save = getsave();
    Il2CppObject* ch = get_local_chapterdata();
    if (!save || !ch) return NO;
    // Unlock chapter target by walking UnLockNextChapter from current up to target.
    Il2CppClass* cc = il2cpp_object_get_class(ch);
    Il2CppMethod* unlockM = il2cpp_class_get_method_from_name(cc, "UnLockNextChapter", 1);
    Il2CppMethod* markM = il2cpp_class_get_method_from_name(cc, "MarkEveryStageCleared", 1);
    Il2CppMethod* curM = il2cpp_class_get_method_from_name(cc, "GetCurrentChapter", 1);
    int32_t cur = 1;
    if (curM) { int32_t mode = 1; void* ca[1] = { &mode }; Il2CppObject* e = NULL; Il2CppObject* r = il2cpp_runtime_invoke(curM, ch, ca, &e); if (r) cur = *(int32_t*)il2cpp_object_unbox(r); }
    int32_t tgt = targetChapter;
    // Mark every stage of target chapter cleared + progress 100%
    if (markM) { void* ma[1] = { &tgt }; Il2CppObject* e = NULL; il2cpp_runtime_invoke(markM, ch, ma, &e); }
    for (int c = cur; c <= tgt; c++) {
        int32_t cc1 = c;
        if (unlockM) { void* ua[1] = { &cc1 }; Il2CppObject* e = NULL; il2cpp_runtime_invoke(unlockM, ch, ua, &e); if (e) ERRLOG(@"UnLockNextChapter(%d) exc=%p", c, e); }
    }
    // Also tell LocalSave chapter win progress 100%
    Il2CppMethod* winM = il2cpp_class_get_method_from_name(gLocalSaveClass, "UpdateChapterWinProgress", 3);
    if (winM) {
        int32_t c1 = tgt, hp = 100, mode = 1;
        void* wa[3] = { &c1, &hp, &mode };
        Il2CppObject* e = NULL;
        il2cpp_runtime_invoke(winM, save, wa, &e);
        ERRLOG(@"UpdateChapterWinProgress(%d,100,1) exc=%p", tgt, e);
    }
    Il2CppMethod* chkM = il2cpp_class_get_method_from_name(gLocalSaveClass, "CheckUnlockNewChapter", 1);
    if (chkM) { int32_t mode = 1; void* ca[1] = { &mode }; Il2CppObject* e = NULL; il2cpp_runtime_invoke(chkM, save, ca, &e); }
    LOG(@"jump_to_chapter(%d) done (from %d)", targetChapter, cur);
    return YES;
}

// --- Add mail with reward ------------------------------------------------
static Il2CppClass* get_string_class(void) {
    static Il2CppClass* strCls = NULL;
    if (strCls) return strCls;
    // scan loaded assemblies for mscorlib / System.Private.CoreLib
    if (!il2cpp_domain_get) resolve_il2cpp();
    Il2CppDomain* dom = il2cpp_domain_get();
    size_t n = 0;
    const Il2CppAssembly** asms = il2cpp_domain_get_assemblies(dom, &n);
    for (size_t i = 0; i < n; i++) {
        Il2CppImage* img = il2cpp_assembly_get_image(asms[i]);
        const char* nm = il2cpp_image_get_name(img);
        if (nm && (strstr(nm, "mscorlib") || strstr(nm, "CoreLib"))) {
            Il2CppClass* c = il2cpp_class_from_name(img, "System", "String");
            if (c) { strCls = c; return c; }
        }
    }
    return NULL;
}

static BOOL add_reward_mail(NSString* title, NSString* content, NSString* rewardString) {
    Il2CppObject* save = getsave();
    if (!save || !rewardString || rewardString.length == 0) return NO;
    Il2CppObject* mail = NULL;
    Il2CppMethod* getMail = il2cpp_class_get_method_from_name(gLocalSaveClass, "get_Mail", 0);
    if (getMail) { Il2CppObject* ge = NULL; mail = il2cpp_runtime_invoke(getMail, save, NULL, &ge); if (ge) ERRLOG(@"get_Mail exc=%p", ge); }
    if (!mail) {
        Il2CppField* mf = il2cpp_class_get_field_from_name(gLocalSaveClass, "Mail");
        if (mf) mail = il2cpp_field_get_value_object(mf, save);
    }
    if (!mail) {
        Il2CppMethod* initMail = il2cpp_class_get_method_from_name(gLocalSaveClass, "InitMail", 0);
        if (initMail) { Il2CppObject* ie = NULL; il2cpp_runtime_invoke(initMail, save, NULL, &ie); ERRLOG(@"InitMail exc=%p", ie); }
        if (getMail) { Il2CppObject* ge2 = NULL; mail = il2cpp_runtime_invoke(getMail, save, NULL, &ge2); }
    }
    if (!mail) { ERRLOG(@"LocalSave.Mail null after get_Mail/InitMail"); return NO; }
    Il2CppClass* mailCls = il2cpp_object_get_class(mail);
    // CMailInfo class (GameProtocol.CMailInfo)
    Il2CppClass* ccls = find_class("GameProtocol", "CMailInfo");
    if (!ccls) ccls = find_class("", "CMailInfo");
    Il2CppClass* strCls = get_string_class();
    if (!ccls || !strCls) { ERRLOG(@"CMailInfo/String class not found ccls=%p strCls=%p", ccls, strCls); return NO; }
    Il2CppObject* cm = il2cpp_object_new(ccls);
    Il2CppMethod* cctor = il2cpp_class_get_method_from_name(ccls, ".ctor", 0);
    if (cctor) { Il2CppObject* ce = NULL; il2cpp_runtime_invoke(cctor, cm, NULL, &ce); }
    // mail ID: prefer NextCheatMailID()
    int64_t mailId = 0;
    Il2CppMethod* nextIdM = il2cpp_class_get_method_from_name(mailCls, "NextCheatMailID", 0);
    if (nextIdM) { Il2CppObject* ne = NULL; Il2CppObject* nr = il2cpp_runtime_invoke(nextIdM, mail, NULL, &ne); if (nr) mailId = *(int64_t*)il2cpp_object_unbox(nr); }
    if (mailId <= 0) mailId = (int64_t)time(NULL) * 1000 + 777;
    uint8_t zero8 = 0;
    il2cpp_field_set_value(cm, il2cpp_class_get_field_from_name(ccls, "IsReaded"), &zero8);
    il2cpp_field_set_value(cm, il2cpp_class_get_field_from_name(ccls, "RewardClaimed"), &zero8);
    il2cpp_field_set_value(cm, il2cpp_class_get_field_from_name(ccls, "m_nMailID"), &mailId);
    int32_t mailType = 1; // NormalRewardMail
    il2cpp_field_set_value(cm, il2cpp_class_get_field_from_name(ccls, "m_nMailType"), &mailType);
    int32_t refundId = 0;
    il2cpp_field_set_value(cm, il2cpp_class_get_field_from_name(ccls, "m_refundID"), &refundId);
    Il2CppString* sTitle = istr(title ?: @"Phan thuong");
    Il2CppString* sContent = istr(content ?: @"Phan thuong NQSH");
    if (sTitle) il2cpp_field_set_value(cm, il2cpp_class_get_field_from_name(ccls, "m_strTitle"), sTitle);
    if (sContent) il2cpp_field_set_value(cm, il2cpp_class_get_field_from_name(ccls, "m_strContent"), sContent);
    // m_argsContent = empty string array
    Il2CppArray* emptyArgs = il2cpp_array_new(strCls, 0);
    if (emptyArgs) il2cpp_field_set_value(cm, il2cpp_class_get_field_from_name(ccls, "m_argsContent"), emptyArgs);
    // m_strReward = string[] tokens split from rewardString by ';'
    NSArray* toks = [rewardString componentsSeparatedByString:@";"];
    NSUInteger nt = 0;
    for (NSString* t in toks) if ([t stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]].length) nt++;
    Il2CppArray* rewards = il2cpp_array_new(strCls, (uint32_t)nt);
    if (rewards) {
        uint8_t* data = (uint8_t*)rewards + 0x20;
        NSUInteger idx = 0;
        for (NSString* t in toks) {
            NSString* tt = [t stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
            if (!tt.length) continue;
            if (idx >= nt) break;
            Il2CppString* ts = istr(tt);
            *(Il2CppString**)(data + idx * 8) = ts;
            idx++;
        }
        il2cpp_field_set_value(cm, il2cpp_class_get_field_from_name(ccls, "m_strReward"), rewards);
    }
    int32_t locType = 2; // Raw
    il2cpp_field_set_value(cm, il2cpp_class_get_field_from_name(ccls, "m_localizeType"), &locType);
    int64_t recvAt = (int64_t)time(NULL);
    il2cpp_field_set_value(cm, il2cpp_class_get_field_from_name(ccls, "m_receivedAt"), &recvAt);
    // insert into localMailData dictionary
    Il2CppField* dfield = il2cpp_class_get_field_from_name(mailCls, "localMailData");
    Il2CppObject* dict = dfield ? il2cpp_field_get_value_object(dfield, mail) : NULL;
    if (!dict) { ERRLOG(@"localMailData dict null"); return NO; }
    Il2CppClass* dcls = il2cpp_object_get_class(dict);
    Il2CppMethod* setItem = il2cpp_class_get_method_from_name(dcls, "set_Item", 2);
    if (!setItem) setItem = il2cpp_class_get_method_from_name(dcls, "Add", 2);
    if (!setItem) { ERRLOG(@"Dictionary set_Item/Add not found"); return NO; }
    void* da[2] = { &mailId, &cm };
    Il2CppObject* de = NULL;
    il2cpp_runtime_invoke(setItem, dict, da, &de);
    ERRLOG(@"direct mail insert id=%lld tokens=%lu exc=%p", mailId, (unsigned long)nt, de);
    if (de) return NO;
    // Mark save dirty so it persists
    Il2CppMethod* markDirty = il2cpp_class_get_method_from_name(gLocalSaveClass, "MarkSaveDirty", 0);
    if (markDirty) { Il2CppObject* me = NULL; il2cpp_runtime_invoke(markDirty, save, NULL, &me); }
    return YES;
}
static BOOL add_item_direct(int itemId, int count) {
    return patch_shop_config(3, itemId, count);
}
static BOOL add_item(int itemId, int count) {
    return add_item_direct(itemId, count);
}



static BOOL grant_avatar(int ident) {
    Il2CppObject* save = getsave();
    int32_t v = ident; void* args[1] = { &v };
    call_method(save, gLocalSaveClass, "GrantAvatar", 1, args, NULL);
    return YES;
}
static BOOL grant_frame(int ident) {
    Il2CppObject* save = getsave();
    int32_t v = ident; void* args[1] = { &v };
    call_method(save, gLocalSaveClass, "GrantFrame", 1, args, NULL);
    return YES;
}
static BOOL grant_title(int ident) {
    Il2CppObject* save = getsave();
    int32_t v = ident; void* args[1] = { &v };
    call_method(save, gLocalSaveClass, "GrantTitle", 1, args, NULL);
    return YES;
}
static BOOL add_card(int cardId, int count) {
    Il2CppObject* save = getsave();
    int32_t a = cardId, b = count; void* args[2] = { &a, &b };
    call_method(save, gLocalSaveClass, "AddCard", 2, args, NULL);
    return YES;
}
static BOOL set_main_level(int level) {
    Il2CppObject* save = getsave();
    int32_t v = level; void* args[1] = { &v };
    call_method(save, gLocalSaveClass, "SetLevel", 1, args, NULL);
    return YES;
}

// --- full data / JSON -------------------------------------------------------

// Returns array of [key, object] for all sync keys: GetSyncKeyDataList()
static NSArray* get_sync_key_list(void) {
    Il2CppObject* save = getsave();
    if (!save || !gLocalSaveClass) return nil;
    Il2CppObject* list = call_method(save, gLocalSaveClass, "GetSyncKeyDataList", 0, NULL, NULL);
    if (!list) return nil;
    void* arr = *(void**)((uint8_t*)list + 0x10);
    int32_t size = *(int32_t*)((uint8_t*)list + 0x18);
    if (!arr || size <= 0) return @[];
    void* vec = *(void**)((uint8_t*)arr + 0x20);
    NSMutableArray* out = [NSMutableArray arrayWithCapacity:(NSUInteger)size];
    for (int32_t i = 0; i < size; i++) {
        uint8_t* elem = (uint8_t*)vec + i * 16;
        Il2CppString* key = *(Il2CppString**)elem;
        Il2CppObject* val = *(Il2CppObject**)(elem + 8);
        NSString* ks = nsstr(key) ?: @"?";
        if (val) [out addObject:@[ks, [NSValue valueWithPointer:val]]];
    }
    return out;
}


static void touch_metas(void) {
    Il2CppObject* save = getsave();
    if (!save || !gLocalSaveClass) return;
    // Preferred path: DataSyncMetaUtil.Touch(ISyncKeyData) for every entry returned by GetSyncKeyDataList().
    Il2CppClass* utilClass = il2cpp_class_from_name(gAssemblyImage, "", "DataSyncMetaUtil");
    if (utilClass) {
        NSArray* keys = get_sync_key_list();
        int viaList = 0;
        for (NSArray* kv in keys) {
            Il2CppObject* val = (Il2CppObject*)[kv[1] pointerValue];
            if (!val) continue;
            void* args[1] = { &val };
            call_method(NULL, utilClass, "Touch", 1, args, NULL);
            viaList++;
        }
        LOG(@"touch_metas: DataSyncMetaUtil.Touch x%d", viaList);
    }
    const char* fields[] = {
        "mSaveData", "mEquip", "mHero", "mGeneral", "mDailyMissionData",
        "mBattlePass", "mLocalEventData", "mKhoaCu", "mChanTinh",
        "mConquest", "mConquestCross", "mMinigame", "mPurchase", "mVersion",
        "mStage", "mTowerData", "mChapter", "mShop", "mChipBox", "mMining",
        "mPatrol", "mCastle", "mCrossbow", "mSkin", "mGeneralChain",
        "mPvPQuest", "mLuckyTreasure", "mTDTalent", "mCardData", "mEndlessData",
        "mBoxChapter", "mDailyLoginReward", "mLibrary", "mShopExchangeJade",
        "mShopExchangeGlory", "mX2Reward", "mShopSpecialPackData",
        "mRetentionPackData", "mRestaurantData", "mShopOffer", "mLimitTimeOffer",
        "mGiftCode", "mAchieveData", "mQuestData", "mRookieQuestData",
        "mWorldBossQuestData", "mEndlessQuestData", "mTDDailyQuest",
        "mTDWeeklyQuest", "mSocialLinkReward", "mDailyDealData", "mWeeklyDealData",
        "mStepAdsRewardData", "mPersonalOfferData", "mHeroPersonalOfferData",
        "mPromoteBannerEventData", "mHeroesBannerEventData", "mAntiCheatData",
    };
    int touched = 0;
    for (size_t i = 0; i < sizeof(fields)/sizeof(fields[0]); i++) {
        Il2CppField* f = il2cpp_class_get_field_from_name(gLocalSaveClass, fields[i]);
        if (!f) continue;
        Il2CppObject* obj = il2cpp_field_get_value_object(f, save);
        if (!obj) continue;
        Il2CppClass* k = il2cpp_object_get_class(obj);
        Il2CppField* metaF = il2cpp_class_get_field_from_name(k, "mMeta");
        if (!metaF) continue;
        Il2CppObject* meta = il2cpp_field_get_value_object(metaF, obj);
        if (!meta) continue;
        Il2CppClass* mk = il2cpp_object_get_class(meta);
        call_method(meta, mk, "Touch", 0, NULL, NULL);
        touched++;
    }
    // mMinigame sub-objects and mSaveData sub-objects share the same meta object (already touched).
    LOG(@"touch_metas: touched %d mMeta objects", touched);
}

static Il2CppObject* find_dsm_instance(void) {
    ensure_game_classes();
    if (!gResourcesClass || !gObjectClass) return NULL;
    Il2CppClass* dsmClass = il2cpp_class_from_name(gAssemblyImage, "com.F4A.MobileThird", "DataSyncManager");
    if (!dsmClass) { LOG(@"DataSyncManager class not found"); return NULL; }
    Il2CppType* t = il2cpp_class_get_type(dsmClass);
    Il2CppObject* typeObj = il2cpp_type_get_object(t);
    void* args[1] = { &typeObj };
    Il2CppObject* arr = call_method(NULL, gResourcesClass, "FindObjectsOfTypeAll", 1, args, NULL);
    if (!arr) return NULL;
    uint32_t len = il2cpp_array_length((Il2CppArray*)arr);
    void* vec = *(void**)((uint8_t*)arr + 0x20);
    for (uint32_t i = 0; i < len; i++) {
        Il2CppObject* o = *(Il2CppObject**)((uint8_t*)vec + i * 8);
        if (!o) continue;
        Il2CppClass* k = il2cpp_object_get_class(o);
        const char* kn = il2cpp_class_get_name(k);
        if (kn && strcmp(kn, "DataSyncManager") == 0) return o;
    }
    return NULL;
}

static void force_save_and_upload(void) {
    Il2CppObject* save = getsave();
    if (!save) return;
    touch_metas();
    call_method(save, gLocalSaveClass, "MarkSaveDirty", 0, NULL, NULL);
    call_method(save, gLocalSaveClass, "PersistSyncKeysNow", 0, NULL, NULL);
    call_method(save, gLocalSaveClass, "FlushAllNow", 0, NULL, NULL);
    LOG(@"local save persisted");
    Il2CppObject* dsm = find_dsm_instance();
    if (!dsm) { LOG(@"DataSyncManager instance not found"); return; }
    Il2CppClass* dsmClass = il2cpp_object_get_class(dsm);
    uint8_t hide = 0; void* nul = NULL;
    void* args[2] = { &hide, &nul };
    Il2CppMethod* m = il2cpp_class_get_method_from_name(dsmClass, "SetUserDataToServer", 2);
    if (!m) { LOG(@"SetUserDataToServer not found"); return; }
    Il2CppObject* exc = NULL;
    il2cpp_runtime_invoke(m, dsm, args, &exc);
    if (exc) { LOG(@"SetUserDataToServer exception"); return; }
    LOG(@"DataSyncManager.SetUserDataToServer called");
}


// ---------------------------------------------------------------------------
// Catalog data (VN names from ConfigLanguage + ConfigEquipStat; compact blobs)
// ---------------------------------------------------------------------------
static const char* kCatalogITEMS =
    "30101|B\341\272\243n V\341\272\275 V\305\251 Kh\303\255|0|2|1|0||\n"
    "30102|B\341\272\243n V\341\272\275 Gi\303\241p|1|2|1|0||\n"
    "30103|B\341\272\243n V\341\272\275 M\305\251|2|2|1|0||\n"
    "30104|B\341\272\243n V\341\272\275 Gi\303\240y|3|2|1|0||\n"
    "30105|B\341\272\243n V\341\272\275 Nh\341\272\253n|4|2|1|0||\n"
    "30106|B\341\272\243n V\341\272\275 \341\272\244n|5|2|1|0||\n"
    "30201|Tinh Hoa Thi\303\252n Ph\303\272|9|2|2|0||\n"
    "30302|H\341\273\217a Long T\306\260\341\273\233ng Qu\303\242n - M\341\272\243nh C\306\260\341\273\235ng H\303\263a|7|2|3|0||\n"
    "30303|Thi\341\272\277t Th\306\260\306\241ng V\341\273\207 - M\341\272\243nh C\306\260\341\273\235ng H\303\263a|7|2|3|0||\n"
    "30304|Phong Tr\341\272\255n S\306\260 - M\341\272\243nh C\306\260\341\273\235ng H\303\263a|7|2|3|0||\n"
    "30305|Th\341\273\247y S\306\260 - M\341\272\243nh C\306\260\341\273\235ng H\303\263a|7|2|3|0||\n"
    "30306|Ho\303\240ng Kim T\306\260\341\273\233ng Qu\303\242n - M\341\272\243nh C\306\260\341\273\235ng H\303\263a|7|2|3|0||\n"
    "30307|Th\341\272\247n Ti\341\273\205n - M\341\272\243nh C\306\260\341\273\235ng H\303\263a|7|2|3|0||\n"
    "30310|C\341\272\247m S\306\260 - M\341\272\243nh C\306\260\341\273\235ng H\303\263a|7|2|3|0||\n"
    "30309|Thi\303\252n L\303\264i S\341\273\251 - M\341\272\243nh C\306\260\341\273\235ng H\303\263a|7|2|3|0||\n"
    "30311|Qu\341\272\243n T\306\260\341\273\243ng S\306\260 - M\341\272\243nh C\306\260\341\273\235ng H\303\263a|7|2|3|0||\n"
    "30701|M\341\272\243nh Kim Tinh|7|2|3|0||\n"
    "30702|M\341\272\243nh Th\341\273\247y Tinh|7|2|3|0||\n"
    "30703|M\341\272\243nh S\306\241n Tinh|7|2|3|0||\n"
    "30704|M\341\272\243nh M\341\273\231c Tinh|7|2|3|0||\n"
    "30705|M\341\272\243nh Kim Quang Ti\341\273\205n|7|2|3|0||\n"
    "30706|M\341\272\243nh Thanh M\341\273\231c Ti\341\273\205n|7|2|3|0||\n"
    "30707|M\341\272\243nh H\303\240n B\304\203ng Ti\341\273\205n|7|2|3|0||\n"
    "30708|M\341\272\243nh Li\341\273\207t H\341\273\217a Ti\341\273\205n|7|2|3|0||\n"
    "30709|M\341\272\243nh Ho\303\240ng Th\341\273\225 Ti\341\273\205n|7|2|3|0||\n"
    "30710|M\341\272\243nh H\341\273\217a Tinh|7|2|3|0||\n"
    "30901|Qu\341\272\267ng Tr\303\271ng Luy\341\273\207n|9|4|9|0||\n"
    "30902|Huy\341\273\201n Thi\341\272\277t|9|5|9|0||\n"
    "31001|Reroll Pot Chip|9|4|10|0||\n"
    "1000100|V\305\251 Kh\303\255 Th\306\260\341\273\235ng|11|0|0|0|Attack + 5|0\n"
    "1010100|Gi\303\241p Th\306\260\341\273\235ng|11|0|0|0|Attack + 5|0\n"
    "1020100|M\305\251 Th\306\260\341\273\235ng|11|0|0|0|Attack + 5|0\n"
    "1030100|Gi\303\240y Th\306\260\341\273\235ng|11|0|0|0|Attack + 5|0\n"
    "1040100|Nh\341\272\253n Th\306\260\341\273\235ng|11|0|0|0|Attack + 5|0\n"
    "1050100|\341\272\244n Th\306\260\341\273\235ng|11|0|0|0|Attack + 5|0\n"
    "1000101|V\305\251 Kh\303\255 Th\306\260\341\273\235ng|0|1|0|0|Attack + 10|0\n"
    "1000102|V\305\251 Kh\303\255 T\341\273\221t|0|2|0|0|Attack + 14|0\n"
    "1000103|V\305\251 Kh\303\255 Hi\341\272\277m|0|3|0|0|Attack + 18|0\n"
    "1000104|V\305\251 Kh\303\255 S\341\273\255 Thi|0|4|0|2|Attack + 20|0\n"
    "1000105|V\305\251 Kh\303\255 Huy\341\273\201n Tho\341\272\241i|0|5|0|3|Attack + 26|0\n"
    "1000201|V\305\251 Kh\303\255 Th\306\260\341\273\235ng|0|1|0|0|Attack + 15|0\n"
    "1000202|V\305\251 Kh\303\255 T\341\273\221t|0|2|0|0|Attack + 21|0\n"
    "1000203|V\305\251 Kh\303\255 Hi\341\272\277m|0|3|0|0|Attack + 27|0\n"
    "1000204|V\305\251 Kh\303\255 S\341\273\255 Thi|0|4|0|2|Attack + 31|0\n"
    "1000205|V\305\251 Kh\303\255 Huy\341\273\201n Tho\341\272\241i|0|5|0|3|Attack + 39|0\n"
    "1000301|V\305\251 Kh\303\255 Th\306\260\341\273\235ng|0|1|0|0|Attack + 20|0\n"
    "1000302|V\305\251 Kh\303\255 T\341\273\221t|0|2|0|0|Attack + 28|0\n"
    "1000303|V\305\251 Kh\303\255 Hi\341\272\277m|0|3|0|0|Attack + 36|0\n"
    "1000304|V\305\251 Kh\303\255 S\341\273\255 Thi|0|4|0|2|Attack + 42|0\n"
    "1000305|V\305\251 Kh\303\255 Huy\341\273\201n Tho\341\272\241i|0|5|0|3|Attack + 52|0\n"
    "1000401|V\305\251 Kh\303\255 Th\306\260\341\273\235ng|0|1|0|0|Attack + 25|0\n"
    "1000402|V\305\251 Kh\303\255 T\341\273\221t|0|2|0|0|Attack + 35|0\n"
    "1000403|V\305\251 Kh\303\255 Hi\341\272\277m|0|3|0|0|Attack + 45|0\n"
    "1000404|V\305\251 Kh\303\255 S\341\273\255 Thi|0|4|0|2|Attack + 53|0\n"
    "1000405|V\305\251 Kh\303\255 Huy\341\273\201n Tho\341\272\241i|0|5|0|3|Attack + 65|0\n"
    "1000406|V\305\251 Kh\303\255 T\341\273\221i Th\306\260\341\273\243ng|0|6|0|4|Attack + 85|0\n"
    "1000407|V\305\251 Kh\303\255 Th\341\272\247n Th\303\241nh|0|7|0|5|Attack + 110|0\n"
    "1000501|V\305\251 Kh\303\255 Th\306\260\341\273\235ng|0|1|0|0|Attack + 30|0\n"
    "1000502|V\305\251 Kh\303\255 T\341\273\221t|0|2|0|0|Attack + 42|0\n"
    "1000503|V\305\251 Kh\303\255 Hi\341\272\277m|0|3|0|0|Attack + 54|0\n"
    "1000504|V\305\251 Kh\303\255 S\341\273\255 Thi|0|4|0|2|Attack + 64|0\n"
    "1000505|V\305\251 Kh\303\255 Huy\341\273\201n Tho\341\272\241i|0|5|0|3|Attack + 78|0\n"
    "1000506|V\305\251 Kh\303\255 T\341\273\221i Th\306\260\341\273\243ng|0|6|0|4|Attack + 102|0\n"
    "1000507|V\305\251 Kh\303\255 Th\341\272\247n Th\303\241nh|0|7|0|5|Attack + 132|0\n"
    "1000601|V\305\251 Kh\303\255 Th\306\260\341\273\235ng|0|1|0|0|Attack + 35|0\n"
    "1000602|V\305\251 Kh\303\255 T\341\273\221t|0|2|0|0|Attack + 49|0\n"
    "1000603|V\305\251 Kh\303\255 Hi\341\272\277m|0|3|0|0|Attack + 63|0\n"
    "1000604|V\305\251 Kh\303\255 S\341\273\255 Thi|0|4|0|2|Attack + 75|0\n"
    "1000605|V\305\251 Kh\303\255 Huy\341\273\201n Tho\341\272\241i|0|5|0|3|Attack + 91|0\n"
    "1000606|V\305\251 Kh\303\255 T\341\273\221i Th\306\260\341\273\243ng|0|6|0|4|Attack + 119|0\n"
    "1000607|V\305\251 Kh\303\255 Th\341\272\247n Th\303\241nh|0|7|0|5|Attack + 154|0\n"
    "1000701|V\305\251 Kh\303\255 Th\306\260\341\273\235ng|0|1|0|0|Attack + 40|0\n"
    "1000702|V\305\251 Kh\303\255 T\341\273\221t|0|2|0|0|Attack + 56|0\n"
    "1000703|V\305\251 Kh\303\255 Hi\341\272\277m|0|3|0|0|Attack + 72|0\n"
    "1000704|V\305\251 Kh\303\255 S\341\273\255 Thi|0|4|0|2|Attack + 86|0\n"
    "1000705|V\305\251 Kh\303\255 Huy\341\273\201n Tho\341\272\241i|0|5|0|3|Attack + 104|0\n"
    "1000706|V\305\251 Kh\303\255 T\341\273\221i Th\306\260\341\273\243ng|0|6|0|4|Attack + 136|0\n"
    "1000707|V\305\251 Kh\303\255 Th\341\272\247n Th\303\241nh|0|7|0|5|Attack + 176|0\n"
    "1010101|Gi\303\241p Th\306\260\341\273\235ng|1|1|0|0|Attack + 10|0\n"
    "1010102|Gi\303\241p T\341\273\221t|1|2|0|0|Attack + 14|0\n"
    "1010103|Gi\303\241p Hi\341\272\277m|1|3|0|0|Attack + 18|0\n"
    "1010104|Gi\303\241p S\341\273\255 Thi|1|4|0|2|Attack + 20|0\n"
    "1010105|Gi\303\241p Huy\341\273\201n Tho\341\272\241i|1|5|0|3|Attack + 26|0\n"
    "1010201|Gi\303\241p Th\306\260\341\273\235ng|1|1|0|0|Attack + 15|0\n"
    "1010202|Gi\303\241p T\341\273\221t|1|2|0|0|Attack + 21|0\n"
    "1010203|Gi\303\241p Hi\341\272\277m|1|3|0|0|Attack + 27|0\n"
    "1010204|Gi\303\241p S\341\273\255 Thi|1|4|0|2|Attack + 31|0\n"
    "1010205|Gi\303\241p Huy\341\273\201n Tho\341\272\241i|1|5|0|3|Attack + 39|0\n"
    "1010301|Gi\303\241p Th\306\260\341\273\235ng|1|1|0|0|Attack + 20|0\n"
    "1010302|Gi\303\241p T\341\273\221t|1|2|0|0|Attack + 28|0\n"
    "1010303|Gi\303\241p Hi\341\272\277m|1|3|0|0|Attack + 36|0\n"
    "1010304|Gi\303\241p S\341\273\255 Thi|1|4|0|2|Attack + 42|0\n"
    "1010305|Gi\303\241p Huy\341\273\201n Tho\341\272\241i|1|5|0|3|Attack + 52|0\n"
    "1010401|Gi\303\241p Th\306\260\341\273\235ng|1|1|0|0|Attack + 25|0\n"
    "1010402|Gi\303\241p T\341\273\221t|1|2|0|0|Attack + 35|0\n"
    "1010403|Gi\303\241p Hi\341\272\277m|1|3|0|0|Attack + 45|0\n"
    "1010404|Gi\303\241p S\341\273\255 Thi|1|4|0|2|Attack + 53|0\n"
    "1010405|Gi\303\241p Huy\341\273\201n Tho\341\272\241i|1|5|0|3|Attack + 65|0\n"
    "1010406|Gi\303\241p T\341\273\221i Th\306\260\341\273\243ng|1|6|0|4|Attack + 85|0\n"
    "1010407|Gi\303\241p Th\341\272\247n Th\303\241nh|1|7|0|5|Attack + 110|0\n"
    "1010501|Gi\303\241p Th\306\260\341\273\235ng|1|1|0|0|Attack + 30|0\n"
    "1010502|Gi\303\241p T\341\273\221t|1|2|0|0|Attack + 42|0\n"
    "1010503|Gi\303\241p Hi\341\272\277m|1|3|0|0|Attack + 54|0\n"
    "1010504|Gi\303\241p S\341\273\255 Thi|1|4|0|2|Attack + 64|0\n"
    "1010505|Gi\303\241p Huy\341\273\201n Tho\341\272\241i|1|5|0|3|Attack + 78|0\n"
    "1010506|Gi\303\241p T\341\273\221i Th\306\260\341\273\243ng|1|6|0|4|Attack + 102|0\n"
    "1010507|Gi\303\241p Th\341\272\247n Th\303\241nh|1|7|0|5|Attack + 132|0\n"
    "1010601|Gi\303\241p Th\306\260\341\273\235ng|1|1|0|0|Attack + 35|0\n"
    "1010602|Gi\303\241p T\341\273\221t|1|2|0|0|Attack + 49|0\n"
    "1010603|Gi\303\241p Hi\341\272\277m|1|3|0|0|Attack + 63|0\n"
    "1010604|Gi\303\241p S\341\273\255 Thi|1|4|0|2|Attack + 75|0\n"
    "1010605|Gi\303\241p Huy\341\273\201n Tho\341\272\241i|1|5|0|3|Attack + 91|0\n"
    "1010606|Gi\303\241p T\341\273\221i Th\306\260\341\273\243ng|1|6|0|4|Attack + 119|0\n"
    "1010607|Gi\303\241p Th\341\272\247n Th\303\241nh|1|7|0|5|Attack + 154|0\n"
    "1010701|Gi\303\241p Th\306\260\341\273\235ng|1|1|0|0|Attack + 40|0\n"
    "1010702|Gi\303\241p T\341\273\221t|1|2|0|0|Attack + 56|0\n"
    "1010703|Gi\303\241p Hi\341\272\277m|1|3|0|0|Attack + 72|0\n"
    "1010704|Gi\303\241p S\341\273\255 Thi|1|4|0|2|Attack + 86|0\n"
    "1010705|Gi\303\241p Huy\341\273\201n Tho\341\272\241i|1|5|0|3|Attack + 104|0\n"
    "1010706|Gi\303\241p T\341\273\221i Th\306\260\341\273\243ng|1|6|0|4|Attack + 136|0\n"
    "1010707|Gi\303\241p Th\341\272\247n Th\303\241nh|1|7|0|5|Attack + 176|0\n"
    "1020101|M\305\251 Th\306\260\341\273\235ng|2|1|0|0|Attack + 10|0\n"
    "1020102|M\305\251 T\341\273\221t|2|2|0|0|Attack + 14|0\n"
    "1020103|M\305\251 Hi\341\272\277m|2|3|0|0|Attack + 18|0\n"
    "1020104|M\305\251 S\341\273\255 Thi|2|4|0|2|Attack + 20|0\n"
    "1020105|M\305\251 Huy\341\273\201n Tho\341\272\241i|2|5|0|3|Attack + 26|0\n"
    "1020201|M\305\251 Th\306\260\341\273\235ng|2|1|0|0|Attack + 15|0\n"
    "1020202|M\305\251 T\341\273\221t|2|2|0|0|Attack + 21|0\n"
    "1020203|M\305\251 Hi\341\272\277m|2|3|0|0|Attack + 27|0\n"
    "1020204|M\305\251 S\341\273\255 Thi|2|4|0|2|Attack + 31|0\n"
    "1020205|M\305\251 Huy\341\273\201n Tho\341\272\241i|2|5|0|3|Attack + 39|0\n"
    "1020301|M\305\251 Th\306\260\341\273\235ng|2|1|0|0|Attack + 20|0\n"
    "1020302|M\305\251 T\341\273\221t|2|2|0|0|Attack + 28|0\n"
    "1020303|M\305\251 Hi\341\272\277m|2|3|0|0|Attack + 36|0\n"
    "1020304|M\305\251 S\341\273\255 Thi|2|4|0|2|Attack + 42|0\n"
    "1020305|M\305\251 Huy\341\273\201n Tho\341\272\241i|2|5|0|3|Attack + 52|0\n"
    "1020401|M\305\251 Th\306\260\341\273\235ng|2|1|0|0|Attack + 25|0\n"
    "1020402|M\305\251 T\341\273\221t|2|2|0|0|Attack + 35|0\n"
    "1020403|M\305\251 Hi\341\272\277m|2|3|0|0|Attack + 45|0\n"
    "1020404|M\305\251 S\341\273\255 Thi|2|4|0|2|Attack + 53|0\n"
    "1020405|M\305\251 Huy\341\273\201n Tho\341\272\241i|2|5|0|3|Attack + 65|0\n"
    "1020406|M\305\251 T\341\273\221i Th\306\260\341\273\243ng|2|6|0|4|Attack + 85|0\n"
    "1020407|M\305\251 Th\341\272\247n Th\303\241nh|2|7|0|5|Attack + 110|0\n"
    "1020501|M\305\251 Th\306\260\341\273\235ng|2|1|0|0|Attack + 30|0\n"
    "1020502|M\305\251 T\341\273\221t|2|2|0|0|Attack + 42|0\n"
    "1020503|M\305\251 Hi\341\272\277m|2|3|0|0|Attack + 54|0\n"
    "1020504|M\305\251 S\341\273\255 Thi|2|4|0|2|Attack + 64|0\n"
    "1020505|M\305\251 Huy\341\273\201n Tho\341\272\241i|2|5|0|3|Attack + 78|0\n"
    "1020506|M\305\251 T\341\273\221i Th\306\260\341\273\243ng|2|6|0|4|Attack + 102|0\n"
    "1020507|M\305\251 Th\341\272\247n Th\303\241nh|2|7|0|5|Attack + 132|0\n"
    "1020601|M\305\251 Th\306\260\341\273\235ng|2|1|0|0|Attack + 35|0\n"
    "1020602|M\305\251 T\341\273\221t|2|2|0|0|Attack + 49|0\n"
    "1020603|M\305\251 Hi\341\272\277m|2|3|0|0|Attack + 63|0\n"
    "1020604|M\305\251 S\341\273\255 Thi|2|4|0|2|Attack + 75|0\n"
    "1020605|M\305\251 Huy\341\273\201n Tho\341\272\241i|2|5|0|3|Attack + 91|0\n"
    "1020606|M\305\251 T\341\273\221i Th\306\260\341\273\243ng|2|6|0|4|Attack + 119|0\n"
    "1020607|M\305\251 Th\341\272\247n Th\303\241nh|2|7|0|5|Attack + 154|0\n"
    "1020701|M\305\251 Th\306\260\341\273\235ng|2|1|0|0|Attack + 40|0\n"
    "1020702|M\305\251 T\341\273\221t|2|2|0|0|Attack + 56|0\n"
    "1020703|M\305\251 Hi\341\272\277m|2|3|0|0|Attack + 72|0\n"
    "1020704|M\305\251 S\341\273\255 Thi|2|4|0|2|Attack + 86|0\n"
    "1020705|M\305\251 Huy\341\273\201n Tho\341\272\241i|2|5|0|3|Attack + 104|0\n"
    "1020706|M\305\251 T\341\273\221i Th\306\260\341\273\243ng|2|6|0|4|Attack + 136|0\n"
    "1020707|M\305\251 Th\341\272\247n Th\303\241nh|2|7|0|5|Attack + 176|0\n"
    "1030101|Gi\303\240y Th\306\260\341\273\235ng|3|1|0|0|Attack + 10|0\n"
    "1030102|Gi\303\240y T\341\273\221t|3|2|0|0|Attack + 14|0\n"
    "1030103|Gi\303\240y Hi\341\272\277m|3|3|0|0|Attack + 18|0\n"
    "1030104|Gi\303\240y S\341\273\255 Thi|3|4|0|2|Attack + 20|0\n"
    "1030105|Gi\303\240y Huy\341\273\201n Tho\341\272\241i|3|5|0|3|Attack + 26|0\n"
    "1030201|Gi\303\240y Th\306\260\341\273\235ng|3|1|0|0|Attack + 15|0\n"
    "1030202|Gi\303\240y T\341\273\221t|3|2|0|0|Attack + 21|0\n"
    "1030203|Gi\303\240y Hi\341\272\277m|3|3|0|0|Attack + 27|0\n"
    "1030204|Gi\303\240y S\341\273\255 Thi|3|4|0|2|Attack + 31|0\n"
    "1030205|Gi\303\240y Huy\341\273\201n Tho\341\272\241i|3|5|0|3|Attack + 39|0\n"
    "1030301|Gi\303\240y Th\306\260\341\273\235ng|3|1|0|0|Attack + 20|0\n"
    "1030302|Gi\303\240y T\341\273\221t|3|2|0|0|Attack + 28|0\n"
    "1030303|Gi\303\240y Hi\341\272\277m|3|3|0|0|Attack + 36|0\n"
    "1030304|Gi\303\240y S\341\273\255 Thi|3|4|0|2|Attack + 42|0\n"
    "1030305|Gi\303\240y Huy\341\273\201n Tho\341\272\241i|3|5|0|3|Attack + 52|0\n"
    "1030401|Gi\303\240y Th\306\260\341\273\235ng|3|1|0|0|Attack + 25|0\n"
    "1030402|Gi\303\240y T\341\273\221t|3|2|0|0|Attack + 35|0\n"
    "1030403|Gi\303\240y Hi\341\272\277m|3|3|0|0|Attack + 45|0\n"
    "1030404|Gi\303\240y S\341\273\255 Thi|3|4|0|2|Attack + 53|0\n"
    "1030405|Gi\303\240y Huy\341\273\201n Tho\341\272\241i|3|5|0|3|Attack + 65|0\n"
    "1030406|Gi\303\240y T\341\273\221i Th\306\260\341\273\243ng|3|6|0|4|Attack + 85|0\n"
    "1030407|Gi\303\240y Th\341\272\247n Th\303\241nh|3|7|0|5|Attack + 110|0\n"
    "1030501|Gi\303\240y Th\306\260\341\273\235ng|3|1|0|0|Attack + 30|0\n"
    "1030502|Gi\303\240y T\341\273\221t|3|2|0|0|Attack + 42|0\n"
    "1030503|Gi\303\240y Hi\341\272\277m|3|3|0|0|Attack + 54|0\n"
    "1030504|Gi\303\240y S\341\273\255 Thi|3|4|0|2|Attack + 64|0\n"
    "1030505|Gi\303\240y Huy\341\273\201n Tho\341\272\241i|3|5|0|3|Attack + 78|0\n"
    "1030506|Gi\303\240y T\341\273\221i Th\306\260\341\273\243ng|3|6|0|4|Attack + 102|0\n"
    "1030507|Gi\303\240y Th\341\272\247n Th\303\241nh|3|7|0|5|Attack + 132|0\n"
    "1030601|Gi\303\240y Th\306\260\341\273\235ng|3|1|0|0|Attack + 35|0\n"
    "1030602|Gi\303\240y T\341\273\221t|3|2|0|0|Attack + 49|0\n"
    "1030603|Gi\303\240y Hi\341\272\277m|3|3|0|0|Attack + 63|0\n"
    "1030604|Gi\303\240y S\341\273\255 Thi|3|4|0|2|Attack + 75|0\n"
    "1030605|Gi\303\240y Huy\341\273\201n Tho\341\272\241i|3|5|0|3|Attack + 91|0\n"
    "1030606|Gi\303\240y T\341\273\221i Th\306\260\341\273\243ng|3|6|0|4|Attack + 119|0\n"
    "1030607|Gi\303\240y Th\341\272\247n Th\303\241nh|3|7|0|5|Attack + 154|0\n"
    "1030701|Gi\303\240y Th\306\260\341\273\235ng|3|1|0|0|Attack + 40|0\n"
    "1030702|Gi\303\240y T\341\273\221t|3|2|0|0|Attack + 56|0\n"
    "1030703|Gi\303\240y Hi\341\272\277m|3|3|0|0|Attack + 72|0\n"
    "1030704|Gi\303\240y S\341\273\255 Thi|3|4|0|2|Attack + 86|0\n"
    "1030705|Gi\303\240y Huy\341\273\201n Tho\341\272\241i|3|5|0|3|Attack + 104|0\n"
    "1030706|Gi\303\240y T\341\273\221i Th\306\260\341\273\243ng|3|6|0|4|Attack + 136|0\n"
    "1030707|Gi\303\240y Th\341\272\247n Th\303\241nh|3|7|0|5|Attack + 176|0\n"
    "1040101|Nh\341\272\253n Th\306\260\341\273\235ng|4|1|0|0|Attack + 10|0\n"
    "1040102|Nh\341\272\253n T\341\273\221t|4|2|0|0|Attack + 14|0\n"
    "1040103|Nh\341\272\253n Hi\341\272\277m|4|3|0|0|Attack + 18|0\n"
    "1040104|Nh\341\272\253n S\341\273\255 Thi|4|4|0|2|Attack + 20|0\n"
    "1040105|Nh\341\272\253n Huy\341\273\201n Tho\341\272\241i|4|5|0|3|Attack + 26|0\n"
    "1040201|Nh\341\272\253n Th\306\260\341\273\235ng|4|1|0|0|Attack + 15|0\n"
    "1040202|Nh\341\272\253n T\341\273\221t|4|2|0|0|Attack + 21|0\n"
    "1040203|Nh\341\272\253n Hi\341\272\277m|4|3|0|0|Attack + 27|0\n"
    "1040204|Nh\341\272\253n S\341\273\255 Thi|4|4|0|2|Attack + 31|0\n"
    "1040205|Nh\341\272\253n Huy\341\273\201n Tho\341\272\241i|4|5|0|3|Attack + 39|0\n"
    "1040301|Nh\341\272\253n Th\306\260\341\273\235ng|4|1|0|0|Attack + 20|0\n"
    "1040302|Nh\341\272\253n T\341\273\221t|4|2|0|0|Attack + 28|0\n"
    "1040303|Nh\341\272\253n Hi\341\272\277m|4|3|0|0|Attack + 36|0\n"
    "1040304|Nh\341\272\253n S\341\273\255 Thi|4|4|0|2|Attack + 42|0\n"
    "1040305|Nh\341\272\253n Huy\341\273\201n Tho\341\272\241i|4|5|0|3|Attack + 52|0\n"
    "1040401|Nh\341\272\253n Th\306\260\341\273\235ng|4|1|0|0|Attack + 25|0\n"
    "1040402|Nh\341\272\253n T\341\273\221t|4|2|0|0|Attack + 35|0\n"
    "1040403|Nh\341\272\253n Hi\341\272\277m|4|3|0|0|Attack + 45|0\n"
    "1040404|Nh\341\272\253n S\341\273\255 Thi|4|4|0|2|Attack + 53|0\n"
    "1040405|Nh\341\272\253n Huy\341\273\201n Tho\341\272\241i|4|5|0|3|Attack + 65|0\n"
    "1040406|Nh\341\272\253n T\341\273\221i Th\306\260\341\273\243ng|4|6|0|4|Attack + 85|0\n"
    "1040407|Nh\341\272\253n Th\341\272\247n Th\303\241nh|4|7|0|5|Attack + 110|0\n"
    "1040501|Nh\341\272\253n Th\306\260\341\273\235ng|4|1|0|0|Attack + 30|0\n"
    "1040502|Nh\341\272\253n T\341\273\221t|4|2|0|0|Attack + 42|0\n"
    "1040503|Nh\341\272\253n Hi\341\272\277m|4|3|0|0|Attack + 54|0\n"
    "1040504|Nh\341\272\253n S\341\273\255 Thi|4|4|0|2|Attack + 64|0\n"
    "1040505|Nh\341\272\253n Huy\341\273\201n Tho\341\272\241i|4|5|0|3|Attack + 78|0\n"
    "1040506|Nh\341\272\253n T\341\273\221i Th\306\260\341\273\243ng|4|6|0|4|Attack + 102|0\n"
    "1040507|Nh\341\272\253n Th\341\272\247n Th\303\241nh|4|7|0|5|Attack + 132|0\n"
    "1040601|Nh\341\272\253n Th\306\260\341\273\235ng|4|1|0|0|Attack + 35|0\n"
    "1040602|Nh\341\272\253n T\341\273\221t|4|2|0|0|Attack + 49|0\n"
    "1040603|Nh\341\272\253n Hi\341\272\277m|4|3|0|0|Attack + 63|0\n"
    "1040604|Nh\341\272\253n S\341\273\255 Thi|4|4|0|2|Attack + 75|0\n"
    "1040605|Nh\341\272\253n Huy\341\273\201n Tho\341\272\241i|4|5|0|3|Attack + 91|0\n"
    "1040606|Nh\341\272\253n T\341\273\221i Th\306\260\341\273\243ng|4|6|0|4|Attack + 119|0\n"
    "1040607|Nh\341\272\253n Th\341\272\247n Th\303\241nh|4|7|0|5|Attack + 154|0\n"
    "1040701|Nh\341\272\253n Th\306\260\341\273\235ng|4|1|0|0|Attack + 40|0\n"
    "1040702|Nh\341\272\253n T\341\273\221t|4|2|0|0|Attack + 56|0\n"
    "1040703|Nh\341\272\253n Hi\341\272\277m|4|3|0|0|Attack + 72|0\n"
    "1040704|Nh\341\272\253n S\341\273\255 Thi|4|4|0|2|Attack + 86|0\n"
    "1040705|Nh\341\272\253n Huy\341\273\201n Tho\341\272\241i|4|5|0|3|Attack + 104|0\n"
    "1040706|Nh\341\272\253n T\341\273\221i Th\306\260\341\273\243ng|4|6|0|4|Attack + 136|0\n"
    "1040707|Nh\341\272\253n Th\341\272\247n Th\303\241nh|4|7|0|5|Attack + 176|0\n"
    "1050101|\341\272\244n Th\306\260\341\273\235ng|5|1|0|0|Attack + 10|0\n"
    "1050102|\341\272\244n T\341\273\221t|5|2|0|0|Attack + 14|0\n"
    "1050103|\341\272\244n Hi\341\272\277m|5|3|0|0|Attack + 18|0\n"
    "1050104|\341\272\244n S\341\273\255 Thi|5|4|0|2|Attack + 20|0\n"
    "1050105|\341\272\244n Huy\341\273\201n Tho\341\272\241i|5|5|0|3|Attack + 26|0\n"
    "1050201|\341\272\244n Th\306\260\341\273\235ng|5|1|0|0|Attack + 15|0\n"
    "1050202|\341\272\244n T\341\273\221t|5|2|0|0|Attack + 21|0\n"
    "1050203|\341\272\244n Hi\341\272\277m|5|3|0|0|Attack + 27|0\n"
    "1050204|\341\272\244n S\341\273\255 Thi|5|4|0|2|Attack + 31|0\n"
    "1050205|\341\272\244n Huy\341\273\201n Tho\341\272\241i|5|5|0|3|Attack + 39|0\n"
    "1050301|\341\272\244n Th\306\260\341\273\235ng|5|1|0|0|Attack + 20|0\n"
    "1050302|\341\272\244n T\341\273\221t|5|2|0|0|Attack + 28|0\n"
    "1050303|\341\272\244n Hi\341\272\277m|5|3|0|0|Attack + 36|0\n"
    "1050304|\341\272\244n S\341\273\255 Thi|5|4|0|2|Attack + 42|0\n"
    "1050305|\341\272\244n Huy\341\273\201n Tho\341\272\241i|5|5|0|3|Attack + 52|0\n"
    "1050401|\341\272\244n Th\306\260\341\273\235ng|5|1|0|0|Attack + 25|0\n"
    "1050402|\341\272\244n T\341\273\221t|5|2|0|0|Attack + 35|0\n"
    "1050403|\341\272\244n Hi\341\272\277m|5|3|0|0|Attack + 45|0\n"
    "1050404|\341\272\244n S\341\273\255 Thi|5|4|0|2|Attack + 53|0\n"
    "1050405|\341\272\244n Huy\341\273\201n Tho\341\272\241i|5|5|0|3|Attack + 65|0\n"
    "1050406|\341\272\244n T\341\273\221i Th\306\260\341\273\243ng|5|6|0|4|Attack + 85|0\n"
    "1050407|\341\272\244n Th\341\272\247n Th\303\241nh|5|7|0|5|Attack + 110|0\n"
    "1050501|\341\272\244n Th\306\260\341\273\235ng|5|1|0|0|Attack + 30|0\n"
    "1050502|\341\272\244n T\341\273\221t|5|2|0|0|Attack + 42|0\n"
    "1050503|\341\272\244n Hi\341\272\277m|5|3|0|0|Attack + 54|0\n"
    "1050504|\341\272\244n S\341\273\255 Thi|5|4|0|2|Attack + 64|0\n"
    "1050505|\341\272\244n Huy\341\273\201n Tho\341\272\241i|5|5|0|3|Attack + 78|0\n"
    "1050506|\341\272\244n T\341\273\221i Th\306\260\341\273\243ng|5|6|0|4|Attack + 102|0\n"
    "1050507|\341\272\244n Th\341\272\247n Th\303\241nh|5|7|0|5|Attack + 132|0\n"
    "1050601|\341\272\244n Th\306\260\341\273\235ng|5|1|0|0|Attack + 35|0\n"
    "1050602|\341\272\244n T\341\273\221t|5|2|0|0|Attack + 49|0\n"
    "1050603|\341\272\244n Hi\341\272\277m|5|3|0|0|Attack + 63|0\n"
    "1050604|\341\272\244n S\341\273\255 Thi|5|4|0|2|Attack + 75|0\n"
    "1050605|\341\272\244n Huy\341\273\201n Tho\341\272\241i|5|5|0|3|Attack + 91|0\n"
    "1050606|\341\272\244n T\341\273\221i Th\306\260\341\273\243ng|5|6|0|4|Attack + 119|0\n"
    "1050607|\341\272\244n Th\341\272\247n Th\303\241nh|5|7|0|5|Attack + 154|0\n"
    "1050701|\341\272\244n Th\306\260\341\273\235ng|5|1|0|0|Attack + 40|0\n"
    "1050702|\341\272\244n T\341\273\221t|5|2|0|0|Attack + 56|0\n"
    "1050703|\341\272\244n Hi\341\272\277m|5|3|0|0|Attack + 72|0\n"
    "1050704|\341\272\244n S\341\273\255 Thi|5|4|0|2|Attack + 86|0\n"
    "1050705|\341\272\244n Huy\341\273\201n Tho\341\272\241i|5|5|0|3|Attack + 104|0\n"
    "1050706|\341\272\244n T\341\273\221i Th\306\260\341\273\243ng|5|6|0|4|Attack + 136|0\n"
    "1050707|\341\272\244n Th\341\272\247n Th\303\241nh|5|7|0|5|Attack + 176|0\n"
    "110001|Linh V\341\272\255t - V\305\251 Kh\303\255|6|1|11|1||0\n"
    "110002|Linh V\341\272\255t - V\305\251 Kh\303\255|6|2|11|1||0\n"
    "110003|Linh V\341\272\255t - V\305\251 Kh\303\255|6|3|11|1||0\n"
    "110004|Linh V\341\272\255t - V\305\251 Kh\303\255|6|4|11|1||0\n"
    "110005|Linh V\341\272\255t - V\305\251 Kh\303\255|6|5|11|1||0\n"
    "110006|Linh V\341\272\255t - V\305\251 Kh\303\255|6|6|11|1||0\n"
    "110007|Linh V\341\272\255t - V\305\251 Kh\303\255|6|7|11|1||0\n"
    "110101|Linh V\341\272\255t - Gi\303\241p|6|1|11|1||0\n"
    "110102|Linh V\341\272\255t - Gi\303\241p|6|2|11|1||0\n"
    "110103|Linh V\341\272\255t - Gi\303\241p|6|3|11|1||0\n"
    "110104|Linh V\341\272\255t - Gi\303\241p|6|4|11|1||0\n"
    "110105|Linh V\341\272\255t - Gi\303\241p|6|5|11|1||0\n"
    "110106|Linh V\341\272\255t - Gi\303\241p|6|6|11|1||0\n"
    "110107|Linh V\341\272\255t - Gi\303\241p|6|7|11|1||0\n"
    "110201|Linh V\341\272\255t - M\305\251|6|1|11|1||0\n"
    "110202|Linh V\341\272\255t - M\305\251|6|2|11|1||0\n"
    "110203|Linh V\341\272\255t - M\305\251|6|3|11|1||0\n"
    "110204|Linh V\341\272\255t - M\305\251|6|4|11|1||0\n"
    "110205|Linh V\341\272\255t - M\305\251|6|5|11|1||0\n"
    "110206|Linh V\341\272\255t - M\305\251|6|6|11|1||0\n"
    "110207|Linh V\341\272\255t - M\305\251|6|7|11|1||0\n"
    "110301|Linh V\341\272\255t - Gi\303\240y|6|1|11|1||0\n"
    "110302|Linh V\341\272\255t - Gi\303\240y|6|2|11|1||0\n"
    "110303|Linh V\341\272\255t - Gi\303\240y|6|3|11|1||0\n"
    "110304|Linh V\341\272\255t - Gi\303\240y|6|4|11|1||0\n"
    "110305|Linh V\341\272\255t - Gi\303\240y|6|5|11|1||0\n"
    "110306|Linh V\341\272\255t - Gi\303\240y|6|6|11|1||0\n"
    "110307|Linh V\341\272\255t - Gi\303\240y|6|7|11|1||0\n"
    "110401|Linh V\341\272\255t - Nh\341\272\253n|6|1|11|1||0\n"
    "110402|Linh V\341\272\255t - Nh\341\272\253n|6|2|11|1||0\n"
    "110403|Linh V\341\272\255t - Nh\341\272\253n|6|3|11|1||0\n"
    "110404|Linh V\341\272\255t - Nh\341\272\253n|6|4|11|1||0\n"
    "110405|Linh V\341\272\255t - Nh\341\272\253n|6|5|11|1||0\n"
    "110406|Linh V\341\272\255t - Nh\341\272\253n|6|6|11|1||0\n"
    "110407|Linh V\341\272\255t - Nh\341\272\253n|6|7|11|1||0\n"
    "110501|Linh V\341\272\255t - D\303\242y Chuy\341\273\201n|6|1|11|1||0\n"
    "110502|Linh V\341\272\255t - D\303\242y Chuy\341\273\201n|6|2|11|1||0\n"
    "110503|Linh V\341\272\255t - D\303\242y Chuy\341\273\201n|6|3|11|1||0\n"
    "110504|Linh V\341\272\255t - D\303\242y Chuy\341\273\201n|6|4|11|1||0\n"
    "110505|Linh V\341\272\255t - D\303\242y Chuy\341\273\201n|6|5|11|1||0\n"
    "110506|Linh V\341\272\255t - D\303\242y Chuy\341\273\201n|6|6|11|1||0\n"
    "110507|Linh V\341\272\255t - D\303\242y Chuy\341\273\201n|6|7|11|1||0\n"
    "30403|M\341\272\243nh Tr\341\273\221ng \304\220\341\273\223ng|8|2|4|0||\n"
    "30404|M\341\272\243nh Thu\341\272\255n Thi\303\252n Ki\341\272\277m|8|2|4|0||\n"
    "30405|M\341\272\243nh Ni\303\252u C\306\241m Th\341\272\241ch Sanh|8|2|4|0||\n"
    "30406|M\341\272\243nh \303\201o Gi\303\241p S\341\272\257t Th\303\241nh Gi\303\263ng|8|2|4|0||\n"
    "30407|M\341\272\243nh \303\224 Long \304\220ao|8|2|4|0||\n"
    "30408|M\341\272\243nh C\341\273\235 S\303\241u Ch\341\273\257 V\303\240ng|8|2|4|0||\n"
    "30409|M\341\272\243nh Binh Th\306\260 Y\341\272\277u L\306\260\341\273\243c|8|2|4|0||\n"
    "30410|M\341\272\243nh Chu\303\264ng Quy \304\220i\341\273\201n|8|2|4|0||\n"
    "30411|M\341\272\243nh S\341\273\253ng T\303\252 R\341\272\275 N\306\260\341\273\233c|8|2|4|0||\n"
    "30412|M\341\272\243nh \304\220\303\240n Th\341\272\247n Th\341\272\241ch Sanh|8|2|4|0||\n"
    "30312|Kim Gi\303\241p H\341\273\225 T\306\260\341\273\233ng - M\341\272\243nh C\306\260\341\273\235ng H\303\263a|7|2|3|0||";
static const char* kCatalogARTIFACTS =
    "30403|Tr\341\273\221ng \304\220\341\273\223ng|4\n"
    "30404|Thu\341\272\255n Thi\303\252n Ki\341\272\277m|5\n"
    "30405|Ni\303\252u C\306\241m Th\341\272\241ch Sanh|3\n"
    "30406|\303\201o Gi\303\241p S\341\272\257t Th\303\241nh Gi\303\263ng|3\n"
    "30407|\303\224 Long \304\220ao|5\n"
    "30408|C\341\273\235 S\303\241u Ch\341\273\257 V\303\240ng|4\n"
    "30409|Binh Th\306\260 Y\341\272\277u L\306\260\341\273\243c|4\n"
    "30410|Chu\303\264ng Quy \304\220i\341\273\201n|5\n"
    "30411|S\341\273\253ng T\303\252 R\341\272\275 N\306\260\341\273\233c|4\n"
    "30412|\304\220\303\240n Th\341\272\247n Th\341\272\241ch Sanh|3";
static const char* kCatalogTITLES =
    "101|Th\341\273\221ng So\303\241i Vi\341\273\205n Chinh|5|Attack + 200\n"
    "102|Tr\341\272\245n Qu\341\273\221c T\306\260\341\273\233ng Qu\303\242n|5|Attack + 140\n"
    "103|B\303\254nh B\341\272\257c T\306\260\341\273\233ng Qu\303\242n|5|Attack + 100\n"
    "104|Chinh Ph\341\272\241t T\306\260\341\273\233ng Qu\303\242n|4|Attack + 60\n"
    "111|Tr\341\272\241ng Nguy\303\252n|5|HPMax + 600\n"
    "112|B\341\272\243ng Nh\303\243n|5|HPMax + 400\n"
    "113|Th\303\241m Hoa|5|HPMax + 250\n"
    "114|Ho\303\240ng Gi\303\241p|4|HPMax + 150\n"
    "123|Duy Ng\303\243 \304\220\341\273\231c T\303\264n|5|Attack + 150\n"
    "121|Th\341\273\221ng So\303\241i Tranh H\303\271ng|5|Attack + 100\n"
    "122|Th\341\273\221ng So\303\241i M\303\271a|5|";
static const char* kCatalogFRAMES =
    "1|Khung m\341\272\267c \304\221\341\273\213nh|1|\n"
    "103|Khung Tr\341\272\241ng Nguy\303\252n|5|HPMax + 600\n"
    "104|Khung B\341\272\243ng Nh\303\243n|5|HPMax + 400\n"
    "105|Khung Th\303\241m Hoa|5|HPMax + 250\n"
    "106|Khung Ho\303\240ng Gi\303\241p|4|HPMax + 150\n"
    "201|Khung Kim Long|5|Attack + 200\n"
    "202|Khung Ng\303\242n H\341\273\225|5|Attack + 140\n"
    "203|Khung \304\220\341\273\223ng L\303\242n|5|Attack + 100\n"
    "204|Khung Thi\341\272\277t M\303\243|4|Attack + 60\n"
    "301|Khung Th\341\273\221ng So\303\241i|5|Attack + 100\n"
    "302|Khung Duy Ng\303\243 \304\220\341\273\231c T\303\264n|5|Attack + 150";
static const char* kCatalogAVATARS =
    "1|Avatar 1|1\n"
    "2|Avatar 2|2\n"
    "3|Avatar 3|3\n"
    "4|Avatar 4|2\n"
    "5|Avatar 5|3\n"
    "6|Avatar 6|3\n"
    "7|Avatar 7|2\n"
    "9|Avatar 9|2\n"
    "10|Avatar 10|3\n"
    "11|Avatar 11|2\n"
    "9003|Avatar 9003|5\n"
    "9004|Avatar 9004|5\n"
    "9005|Avatar 9005|5\n"
    "9006|Avatar 9006|4\n"
    "9101|Kim Gi\303\241p Nguy\303\252n So\303\241i|5\n"
    "9102|H\341\273\225 Uy \304\220\341\272\241i T\306\260\341\273\233ng|5\n"
    "9103|Ph\341\272\245t K\341\273\263 Ti\303\252n Phong|4\n"
    "9104|Tr\306\260\341\273\235ng Th\306\260\306\241ng Tr\303\241ng S\304\251|3\n"
    "9105|Avatar 9105|4\n"
    "12|Avatar 12|2";

static const char* kBuyConfigBlob __attribute__((unused)) =
    "1|1|B\341\272\241c|Ti\341\273\201n t\341\273\207|Gold\n"
    "1|2|V\303\240ng|Ti\341\273\201n t\341\273\207|Diamond\n"
    "1|3|L\306\260\306\241ng Th\341\272\243o|Ti\341\273\201n t\341\273\207|Key\n"
    "1|4|B\303\271a h\341\273\223i sinh|Ti\341\273\201n t\341\273\207|Reborn\n"
    "1|5|V\303\251 Th\303\241p|Ti\341\273\201n t\341\273\207|TowerTicket\n"
    "1|6|\304\220i\341\273\203m Nhi\341\273\207m vu|Ti\341\273\201n t\341\273\207|QuestPoint\n"
    "1|7|GoldPerHour|Ti\341\273\201n t\341\273\207|GoldPerHour\n"
    "1|8|V\303\251 V\303\262ng quay|Ti\341\273\201n t\341\273\207|LuckyWheelTicket\n"
    "1|9|RecurringPoint|Ti\341\273\201n t\341\273\207|RecurringPoint\n"
    "1|10|1 Ng\303\240y VIP|Ti\341\273\201n t\341\273\207|VIPDuration\n"
    "1|11|RookieQuestPoint|Ti\341\273\201n t\341\273\207|RookieQuestPoint\n"
    "1|12|QuickBattleAttemps|Ti\341\273\201n t\341\273\207|QuickBattleAttemps\n"
    "1|13|1 Ng\303\240y Mi\341\273\205n Qu\341\272\243ng C\303\241o|Ti\341\273\201n t\341\273\207|AdFreeDuration\n"
    "1|14|Cu\341\273\221c|Ti\341\273\201n t\341\273\207|IslandPickaxe\n"
    "1|15|D\306\260a H\341\272\245u|Ti\341\273\201n t\341\273\207|Watermelon\n"
    "1|16|AutoPlayDuration|Ti\341\273\201n t\341\273\207|AutoPlayDuration\n"
    "1|21|Ch\303\254a B\341\272\241c|Ti\341\273\201n t\341\273\207|KeyChipBoxNormal\n"
    "1|22|Ch\303\254a Kim c\306\260\306\241ng|Ti\341\273\201n t\341\273\207|KeyChipBoxEpic\n"
    "1|23|AC|Ti\341\273\201n t\341\273\207|AC\n"
    "1|24|L\341\273\207nh B\303\240i Th\303\255 Luy\341\273\207n|Ti\341\273\201n t\341\273\207|Ticket_TrialOfStrength\n"
    "1|25|Ng\303\240 Voi|Ti\341\273\201n t\341\273\207|Ivory\n"
    "1|26|V\303\251 Khai M\341\273\217|Ti\341\273\201n t\341\273\207|MiningTicket\n"
    "1|27|\304\220i\341\273\203m nhi\341\273\207m v\341\273\245 ng\303\240y|Ti\341\273\201n t\341\273\207|DailyQuestPoint\n"
    "1|28|\304\220i\341\273\203m nhi\341\273\207m v\341\273\245 tu\341\272\247n|Ti\341\273\201n t\341\273\207|WeeklyQuestPoint\n"
    "1|29|G\341\273\227|Ti\341\273\201n t\341\273\207|Lumber\n"
    "1|30|\304\220\303\241|Ti\341\273\201n t\341\273\207|Stone\n"
    "1|31|S\341\272\257t|Ti\341\273\201n t\341\273\207|Ore\n"
    "1|32|V\303\251 Ch\341\272\261n Tinh|Ti\341\273\201n t\341\273\207|ChanTinhTicket\n"
    "1|37|Xu Lam|Ti\341\273\201n t\341\273\207|ConquestBlueSupply\n"
    "1|38|Xu V\303\240ng|Ti\341\273\201n t\341\273\207|ConquestGoldSupply\n"
    "1|39|Huy Hi\341\273\207u Th\306\260\341\273\235ng|Ti\341\273\201n t\341\273\207|ConquestBlueSeal\n"
    "1|40|Huy Hi\341\273\207u Ho\303\240ng Kim|Ti\341\273\201n t\341\273\207|ConquestGoldSeal\n"
    "1|41|Xu Lam|Ti\341\273\201n t\341\273\207|BlueSupply\n"
    "1|42|Xu V\303\240ng|Ti\341\273\201n t\341\273\207|GoldSupply\n"
    "1|43|Huy Hi\341\273\207u Th\306\260\341\273\235ng|Ti\341\273\201n t\341\273\207|BlueSeal\n"
    "1|44|Huy Hi\341\273\207u Ho\303\240ng Kim|Ti\341\273\201n t\341\273\207|GoldSeal\n"
    "1|45|\341\272\244n Quang Vinh|Ti\341\273\201n t\341\273\207|GlorySeal\n"
    "1|50|P1|Ti\341\273\201n t\341\273\207|P1\n"
    "1|51|P2|Ti\341\273\201n t\341\273\207|P2\n"
    "1|52|P3|Ti\341\273\201n t\341\273\207|P3\n"
    "1|60|Kh\341\272\277 V\303\240ng|Ti\341\273\201n t\341\273\207|JadeToken\n"
    "1|61|X\303\272c X\341\272\257c|Ti\341\273\201n t\341\273\207|MonopolyDice\n"
    "1|62|Ph\303\271 Hi\341\273\207u Khoa B\341\272\243ng|Ti\341\273\201n t\341\273\207|KhoaCuToken\n"
    "1|63|T\303\272i C\341\272\251m Nang|Ti\341\273\201n t\341\273\207|KhoaCuHintBag\n"
    "1|64|B\303\272t L\303\264ng|Ti\341\273\201n t\341\273\207|KhoaCuBrush\n"
    "1|65|\304\220i\341\273\203m \304\220\341\272\245u Tr\306\260\341\273\235ng|Ti\341\273\201n t\341\273\207|ArenaPoint\n"
    "1|66|PvPTicket|Ti\341\273\201n t\341\273\207|PvPTicket\n"
    "1|67|Chu\303\264ng Gi\303\241ng Sinh|Ti\341\273\201n t\341\273\207|XmasBell\n"
    "1|68|B\303\264ng Tuy\341\272\277t|Ti\341\273\201n t\341\273\207|XmasSnowflake\n"
    "1|101|V\341\272\255t ph\341\272\251m ng\341\272\253u nhi\303\252n - Th\306\260\341\273\235ng|Ti\341\273\201n t\341\273\207|Equip_Random_Quality_1\n"
    "1|102|V\341\272\255t ph\341\272\251m ng\341\272\253u nhi\303\252n - Hi\341\272\277m|Ti\341\273\201n t\341\273\207|Equip_Random_Quality_2\n"
    "1|103|V\341\272\255t ph\341\272\251m ng\341\272\253u nhi\303\252n - S\341\273\255 Thi|Ti\341\273\201n t\341\273\207|Equip_Random_Quality_3\n"
    "1|104|V\341\272\255t ph\341\272\251m ng\341\272\253u nhi\303\252n - Huy\341\273\201n Tho\341\272\241i|Ti\341\273\201n t\341\273\207|Equip_Random_Quality_4\n"
    "1|105|V\341\272\255t ph\341\272\251m ng\341\272\253u nhi\303\252n - B\341\272\245t Di\341\273\207t|Ti\341\273\201n t\341\273\207|Equip_Random_Quality_5\n"
    "1|106|V\341\272\255t ph\341\272\251m ng\341\272\253u nhi\303\252n - T\341\273\221i Th\306\260\341\273\243ng|Ti\341\273\201n t\341\273\207|Equip_Random_Quality_6\n"
    "1|107|V\341\272\255t ph\341\272\251m ng\341\272\253u nhi\303\252n - Th\341\272\247n Th\303\241nh|Ti\341\273\201n t\341\273\207|Equip_Random_Quality_7\n"
    "1|108|V\341\272\255t ph\341\272\251m ng\341\272\253u nhi\303\252n - Saitama|Ti\341\273\201n t\341\273\207|Equip_Random_Quality_8\n"
    "1|111|V\305\251 kh\303\255 ng\341\272\253u nhi\303\252n - Th\306\260\341\273\235ng|Ti\341\273\201n t\341\273\207|WeaponRandomCommon\n"
    "1|112|V\305\251 kh\303\255 ng\341\272\253u nhi\303\252n - Hi\341\272\277m|Ti\341\273\201n t\341\273\207|WeaponRandomRare\n"
    "1|113|V\305\251 kh\303\255 ng\341\272\253u nhi\303\252n - S\341\273\255 Thi|Ti\341\273\201n t\341\273\207|WeaponRandomEpic\n"
    "1|114|V\305\251 kh\303\255 ng\341\272\253u nhi\303\252n - Huy\341\273\201n Tho\341\272\241i|Ti\341\273\201n t\341\273\207|WeaponRandomLegendary\n"
    "1|115|WeaponRandomImmortal|Ti\341\273\201n t\341\273\207|WeaponRandomImmortal\n"
    "1|116|WeaponRandomUltimate|Ti\341\273\201n t\341\273\207|WeaponRandomUltimate\n"
    "1|121|Gi\303\241p ng\341\272\253u nhi\303\252n - Th\306\260\341\273\235ng|Ti\341\273\201n t\341\273\207|ArmorRandomCommon\n"
    "1|122|Gi\303\241p ng\341\272\253u nhi\303\252n - Hi\341\272\277m|Ti\341\273\201n t\341\273\207|ArmorRandomRare\n"
    "1|123|Gi\303\241p ng\341\272\253u nhi\303\252n - S\341\273\255 Thi|Ti\341\273\201n t\341\273\207|ArmorRandomEpic\n"
    "1|124|Gi\303\241p ng\341\272\253u nhi\303\252n - Huy\341\273\201n Tho\341\272\241i|Ti\341\273\201n t\341\273\207|ArmorRandomLegendary\n"
    "1|125|ArmorRandomImmortal|Ti\341\273\201n t\341\273\207|ArmorRandomImmortal\n"
    "1|126|ArmorRandomUltimate|Ti\341\273\201n t\341\273\207|ArmorRandomUltimate\n"
    "1|141|Gi\303\240y ng\341\272\253u nhi\303\252n - Th\306\260\341\273\235ng|Ti\341\273\201n t\341\273\207|BoostRandomCommon\n"
    "1|142|Gi\303\240y ng\341\272\253u nhi\303\252n - Hi\341\272\277m|Ti\341\273\201n t\341\273\207|BoostRandomRare\n"
    "1|143|Gi\303\240y ng\341\272\253u nhi\303\252n - S\341\273\255 Thi|Ti\341\273\201n t\341\273\207|BoostRandomEpic\n"
    "1|144|Gi\303\240y ng\341\272\253u nhi\303\252n - Huy\341\273\201n Tho\341\272\241i|Ti\341\273\201n t\341\273\207|BoostRandomLegendary\n"
    "1|145|BoostRandomImmortal|Ti\341\273\201n t\341\273\207|BoostRandomImmortal\n"
    "1|146|BoostRandomUltimate|Ti\341\273\201n t\341\273\207|BoostRandomUltimate\n"
    "1|151|N\303\263n ng\341\272\253u nhi\303\252n - Th\306\260\341\273\235ng|Ti\341\273\201n t\341\273\207|HelmetRandomCommon\n"
    "1|152|N\303\263n ng\341\272\253u nhi\303\252n - Hi\341\272\277m|Ti\341\273\201n t\341\273\207|HelmetRandomRare\n"
    "1|153|N\303\263n ng\341\272\253u nhi\303\252n - S\341\273\255 Thi|Ti\341\273\201n t\341\273\207|HelmetRandomEpic\n"
    "1|154|N\303\263n ng\341\272\253u nhi\303\252n - Huy\341\273\201n Tho\341\272\241i|Ti\341\273\201n t\341\273\207|HelmetRandomLegendary\n"
    "1|155|HelmetRandomImmortal|Ti\341\273\201n t\341\273\207|HelmetRandomImmortal\n"
    "1|156|HelmetRandomUltimate|Ti\341\273\201n t\341\273\207|HelmetRandomUltimate\n"
    "1|161|Tr\341\273\243 th\341\273\247 ng\341\272\253u nhi\303\252n - Th\306\260\341\273\235ng|Ti\341\273\201n t\341\273\207|AccessoryRandomCommon\n"
    "1|162|Tr\341\273\243 th\341\273\247 ng\341\272\253u nhi\303\252n - Hi\341\272\277m|Ti\341\273\201n t\341\273\207|AccessoryRandomRare\n"
    "1|163|Tr\341\273\243 th\341\273\247 ng\341\272\253u nhi\303\252n - S\341\273\255 Thi|Ti\341\273\201n t\341\273\207|AccessoryRandomEpic\n"
    "1|164|Tr\341\273\243 th\341\273\247 ng\341\272\253u nhi\303\252n - Huy\341\273\201n Tho\341\272\241i|Ti\341\273\201n t\341\273\207|AccessoryRandomLegendary\n"
    "1|165|AccessoryRandomImmortal|Ti\341\273\201n t\341\273\207|AccessoryRandomImmortal\n"
    "1|166|AccessoryRandomUltimate|Ti\341\273\201n t\341\273\207|AccessoryRandomUltimate\n"
    "1|201|B\341\272\243n V\341\272\275 Ng\341\272\253u Nhi\303\252n|Ti\341\273\201n t\341\273\207|EquipExp_Random\n"
    "1|202|Tinh Hoa Thi\303\252n Ph\303\272|Ti\341\273\201n t\341\273\207|SoulStone\n"
    "1|203|M\341\272\243nh T\306\260\341\273\233ng Ng\341\272\253u Nhi\303\252n|Ti\341\273\201n t\341\273\207|General_Fragment_Random\n"
    "1|204|M\341\272\243nh B\341\272\243o V\341\272\255t Ng\341\272\253u Nhi\303\252n|Ti\341\273\201n t\341\273\207|ArtifactFragment_Random\n"
    "1|205|M\341\272\243nh B\341\272\243o V\341\272\255t Hi\341\272\277m Ng\341\272\253u Nhi\303\252n|Ti\341\273\201n t\341\273\207|RareArtifactFragment_Random\n"
    "1|206|M\341\272\243nh B\341\272\243o V\341\272\255t S\341\273\255 Thi Ng\341\272\253u Nhi\303\252n|Ti\341\273\201n t\341\273\207|EpicArtifactFragment_Random\n"
    "1|207|M\341\272\243nh B\341\272\243o V\341\272\255t Huy\341\273\201n Tho\341\272\241i Ng\341\272\253u Nhi\303\252n|Ti\341\273\201n t\341\273\207|LegendArtifactFragment_Random\n"
    "1|301|Qu\341\272\243ng c\303\241o Mi\341\273\205n ph\303\255|Ti\341\273\201n t\341\273\207|\n"
    "1|600|Ph\341\272\247n Qu\303\240 Ng\341\272\253u Nhi\303\252n|Ti\341\273\201n t\341\273\207|Random_Chest\n"
    "1|601|Normal_Pass_Chest|Ti\341\273\201n t\341\273\207|Normal_Pass_Chest\n"
    "1|602|Rare_Pass_Chest|Ti\341\273\201n t\341\273\207|Rare_Pass_Chest\n"
    "1|603|Epic_Pass_Chest|Ti\341\273\201n t\341\273\207|Epic_Pass_Chest\n"
    "1|604|Legend_Pass_Chest|Ti\341\273\201n t\341\273\207|Legend_Pass_Chest\n"
    "1|605|R\306\260\306\241ng B\303\241u V\341\272\255t V\303\240ng|Ti\341\273\201n t\341\273\207|Gift_Chest\n"
    "1|606|R\306\260\306\241ng B\303\241u V\341\272\255t V\303\240ng Kh\341\273\225ng L\341\273\223|Ti\341\273\201n t\341\273\207|Gift_Chest_Large\n"
    "1|1001|Kinh Nghi\341\273\207m Chi\341\272\277n \304\220\341\272\245u|Ti\341\273\201n t\341\273\207|LevelExp\n"
    "1|1002|B\341\272\241c|Ti\341\273\201n t\341\273\207|BattleGold\n"
    "1|1003|V\303\240ng|Ti\341\273\201n t\341\273\207|BattleDiamond\n"
    "1|1101|Linh V\341\272\255t Ng\341\272\253u Nhi\303\252n - Th\306\260\341\273\235ng|Ti\341\273\201n t\341\273\207|Chip_Random_Common\n"
    "1|1102|Linh V\341\272\255t Ng\341\272\253u Nhi\303\252n - T\341\273\221t|Ti\341\273\201n t\341\273\207|Chip_Random_Fine\n"
    "1|1103|Linh V\341\272\255t Ng\341\272\253u Nhi\303\252n - Hi\341\272\277m|Ti\341\273\201n t\341\273\207|Chip_Random_Rare\n"
    "1|1104|Linh V\341\272\255t Ng\341\272\253u Nhi\303\252n - S\341\273\255 Thi|Ti\341\273\201n t\341\273\207|Chip_Random_Epic\n"
    "1|1105|Linh V\341\272\255t Ng\341\272\253u Nhi\303\252n - Huy\341\273\201n Tho\341\272\241i|Ti\341\273\201n t\341\273\207|Chip_Random_Legendary\n"
    "1|1106|Linh V\341\272\255t Ng\341\272\253u Nhi\303\252n - T\341\273\221i Th\306\260\341\273\243ng|Ti\341\273\201n t\341\273\207|Chip_Random_Ultimate\n"
    "1|1107|Linh V\341\272\255t Ng\341\272\253u Nhi\303\252n - Th\341\272\247n Th\303\241nh|Ti\341\273\201n t\341\273\207|Chip_Random_Godlike\n"
    "1|2000|CustomParticle|Ti\341\273\201n t\341\273\207|CustomParticle\n"
    "1|2031|M\341\272\243nh T\306\260\341\273\233ng Ng\341\272\253u Nhi\303\252n|Ti\341\273\201n t\341\273\207|General_Fragment_Random_VN\n"
    "1|2032|M\341\272\243nh T\306\260\341\273\233ng Ng\341\273\245y Ng\341\272\253u Nhi\303\252n|Ti\341\273\201n t\341\273\207|\n"
    "1|2033|M\341\272\243nh T\306\260\341\273\233ng Ng\303\264 Ng\341\272\253u Nhi\303\252n|Ti\341\273\201n t\341\273\207|\n"
    "1|3001|FTVPoint|Ti\341\273\201n t\341\273\207|FTVPoint\n"
    "1|3002|QPoint|Ti\341\273\201n t\341\273\207|QPoint\n"
    "1|3003|RootToken|Ti\341\273\201n t\341\273\207|RootToken\n"
    "1|10012345|Trang B\341\273\213 Huy\341\273\201n Tho\341\272\241i - B\341\272\255c 1 Ng\341\272\253u Nhi\303\252n|Ti\341\273\201n t\341\273\207|\n"
    "1|11000000|Trang B\341\273\213 Th\306\260\341\273\235ng - B\341\272\255c 1 Ng\341\272\253u Nhi\303\252n|Ti\341\273\201n t\341\273\207|Gear_Random_Tier_1_Common\n"
    "1|11200000|Trang B\341\273\213 T\341\273\221t - B\341\272\255c 1 Ng\341\272\253u Nhi\303\252n|Ti\341\273\201n t\341\273\207|Gear_Random_Tier_1_Common_Fine\n"
    "1|11230000|Trang B\341\273\213 Hi\341\272\277m - B\341\272\255c 1 Ng\341\272\253u Nhi\303\252n|Ti\341\273\201n t\341\273\207|Gear_Random_Tier_1_Common_Rare\n"
    "1|11234000|Trang B\341\273\213 S\341\273\255 Thi - B\341\272\255c 1 Ng\341\272\253u Nhi\303\252n|Ti\341\273\201n t\341\273\207|Gear_Random_Tier_1_Common_Epic\n"
    "1|12000000|Trang b\341\273\213 T\341\273\221t - B\341\272\255c 1 ng\341\272\253u nhi\303\252n|Ti\341\273\201n t\341\273\207|\n"
    "1|12345000|Trang B\341\273\213 Huy\341\273\201n Tho\341\272\241i - B\341\272\255c 1 Ng\341\272\253u Nhi\303\252n|Ti\341\273\201n t\341\273\207|\n"
    "1|14000000|Trang B\341\273\213 S\341\273\255 Thi - B\341\272\255c 1|Ti\341\273\201n t\341\273\207|\n"
    "1|21000000|Trang B\341\273\213 Th\306\260\341\273\235ng - B\341\272\255c 2 Ng\341\272\253u Nhi\303\252n|Ti\341\273\201n t\341\273\207|Gear_Random_Tier_2_Common\n"
    "1|21200000|Trang B\341\273\213 T\341\273\221t - B\341\272\255c 2 Ng\341\272\253u Nhi\303\252n|Ti\341\273\201n t\341\273\207|Gear_Random_Tier_2_Common_Fine\n"
    "1|21230000|Trang B\341\273\213 Hi\341\272\277m - B\341\272\255c 2 Ng\341\272\253u Nhi\303\252n|Ti\341\273\201n t\341\273\207|Gear_Random_Tier_2_Common_Rare\n"
    "1|21234000|Trang B\341\273\213 S\341\273\255 Thi - B\341\272\255c 2 Ng\341\272\253u Nhi\303\252n|Ti\341\273\201n t\341\273\207|Gear_Random_Tier_2_Common_Epic\n"
    "1|22000000|Trang b\341\273\213 T\341\273\221t - B\341\272\255c 2 ng\341\272\253u nhi\303\252n|Ti\341\273\201n t\341\273\207|\n"
    "1|22345000|Trang B\341\273\213 Huy\341\273\201n Tho\341\272\241i - B\341\272\255c 2 Ng\341\272\253u Nhi\303\252n|Ti\341\273\201n t\341\273\207|\n"
    "1|24000000|Trang B\341\273\213 S\341\273\255 Thi - B\341\272\255c 2|Ti\341\273\201n t\341\273\207|\n"
    "1|31000000|Trang B\341\273\213 Th\306\260\341\273\235ng - B\341\272\255c 3 Ng\341\272\253u Nhi\303\252n|Ti\341\273\201n t\341\273\207|Gear_Random_Tier_3_Common\n"
    "1|31200000|Trang B\341\273\213 T\341\273\221t - B\341\272\255c 3  Ng\341\272\253u Nhi\303\252n|Ti\341\273\201n t\341\273\207|Gear_Random_Tier_3_Common_Fine\n"
    "1|31230000|Trang B\341\273\213 Hi\341\272\277m - B\341\272\255c 3 Ng\341\272\253u Nhi\303\252n|Ti\341\273\201n t\341\273\207|Gear_Random_Tier_3_Common_Rare\n"
    "1|31234000|Trang B\341\273\213 S\341\273\255 Thi - B\341\272\255c 3 Ng\341\272\253u Nhi\303\252n|Ti\341\273\201n t\341\273\207|Gear_Random_Tier_3_Common_Epic\n"
    "1|32345000|Trang B\341\273\213 Huy\341\273\201n Tho\341\272\241i - B\341\272\255c 3 Ng\341\272\253u Nhi\303\252n|Ti\341\273\201n t\341\273\207|\n"
    "1|34000000|Trang B\341\273\213 S\341\273\255 Thi - B\341\272\255c 3|Ti\341\273\201n t\341\273\207|\n"
    "1|41000000|Trang B\341\273\213 Th\306\260\341\273\235ng - B\341\272\255c 4 Ng\341\272\253u Nhi\303\252n|Ti\341\273\201n t\341\273\207|Gear_Random_Tier_4_Common\n"
    "1|41200000|Trang B\341\273\213 T\341\273\221t - B\341\272\255c 4 Ng\341\272\253u Nhi\303\252n|Ti\341\273\201n t\341\273\207|Gear_Random_Tier_4_Common_Fine\n"
    "1|41230000|Trang B\341\273\213 Hi\341\272\277m - B\341\272\255c 4 Ng\341\272\253u Nhi\303\252n|Ti\341\273\201n t\341\273\207|Gear_Random_Tier_4_Common_Rare\n"
    "1|41234000|Trang B\341\273\213 S\341\273\255 Thi -  B\341\272\255c 4 Ng\341\272\253u Nhi\303\252n|Ti\341\273\201n t\341\273\207|Gear_Random_Tier_4_Common_Epic\n"
    "1|42345000|Trang B\341\273\213 Huy\341\273\201n Tho\341\272\241i - B\341\272\255c 4 Ng\341\272\253u Nhi\303\252n|Ti\341\273\201n t\341\273\207|\n"
    "1|44000000|Trang B\341\273\213 S\341\273\255 Thi - B\341\272\255c 4|Ti\341\273\201n t\341\273\207|\n"
    "1|51000000|Trang B\341\273\213 Th\306\260\341\273\235ng - B\341\272\255c 5 Ng\341\272\253u Nhi\303\252n|Ti\341\273\201n t\341\273\207|\n"
    "1|51200000|Trang B\341\273\213 T\341\273\221t - B\341\272\255c 5 Ng\341\272\253u Nhi\303\252n|Ti\341\273\201n t\341\273\207|\n"
    "1|52345000|Trang B\341\273\213 Huy\341\273\201n Tho\341\272\241i - B\341\272\255c 5 Ng\341\272\253u Nhi\303\252n|Ti\341\273\201n t\341\273\207|\n"
    "1|54000000|Trang B\341\273\213 S\341\273\255 Thi - B\341\272\255c 5|Ti\341\273\201n t\341\273\207|\n"
    "1|55000000|Trang B\341\273\213 Huy\341\273\201n Tho\341\272\241i - B\341\272\255c 5|Ti\341\273\201n t\341\273\207|\n"
    "1|61000000|Trang B\341\273\213 Th\306\260\341\273\235ng - B\341\272\255c 6 Ng\341\272\253u Nhi\303\252n|Ti\341\273\201n t\341\273\207|\n"
    "1|61200000|Trang B\341\273\213 T\341\273\221t - B\341\272\255c 6 Ng\341\272\253u Nhi\303\252n|Ti\341\273\201n t\341\273\207|\n"
    "1|64000000|Trang B\341\273\213 S\341\273\255 Thi - B\341\272\255c 6|Ti\341\273\201n t\341\273\207|\n"
    "1|65000000|Trang B\341\273\213 Huy\341\273\201n Tho\341\272\241i - B\341\272\255c 6|Ti\341\273\201n t\341\273\207|\n"
    "1|71000000|Trang B\341\273\213 Th\306\260\341\273\235ng - B\341\272\255c 7 Ng\341\272\253u Nhi\303\252n|Ti\341\273\201n t\341\273\207|\n"
    "1|71200000|Trang B\341\273\213 T\341\273\221t - B\341\272\255c 7 Ng\341\272\253u Nhi\303\252n|Ti\341\273\201n t\341\273\207|\n"
    "1|74000000|Trang B\341\273\213 S\341\273\255 Thi - B\341\272\255c 7|Ti\341\273\201n t\341\273\207|\n"
    "1|75000000|Trang B\341\273\213 Huy\341\273\201n Tho\341\272\241i - B\341\272\255c 7|Ti\341\273\201n t\341\273\207|\n"
    "3|30101|B\341\272\243n V\341\272\275 V\305\251 Kh\303\255|B\341\272\243n v\341\272\275|Weapon\n"
    "3|30102|B\341\272\243n V\341\272\275 Gi\303\241p|B\341\272\243n v\341\272\275|Armor\n"
    "3|30103|B\341\272\243n V\341\272\275 M\305\251|B\341\272\243n v\341\272\275|Helm\n"
    "3|30104|B\341\272\243n V\341\272\275 Gi\303\240y|B\341\272\243n v\341\272\275|Shoes\n"
    "3|30105|B\341\272\243n V\341\272\275 Nh\341\272\253n|B\341\272\243n v\341\272\275|Ring\n"
    "3|30106|B\341\272\243n V\341\272\275 \341\272\244n|B\341\272\243n v\341\272\275|Necklace\n"
    "3|30201|Tinh Hoa Thi\303\252n Ph\303\272|Tinh hoa|SoulStone - hero talent\n"
    "3|30302|H\341\273\217a Long T\306\260\341\273\233ng Qu\303\242n - M\341\272\243nh C\306\260\341\273\235ng H\303\263a|M\341\272\243nh t\306\260\341\273\233ng|QuangTrung's Fragment\n"
    "3|30303|Thi\341\272\277t Th\306\260\306\241ng V\341\273\207 - M\341\272\243nh C\306\260\341\273\235ng H\303\263a|M\341\272\243nh t\306\260\341\273\233ng|TranHungDao's Fragment\n"
    "3|30304|Phong Tr\341\272\255n S\306\260 - M\341\272\243nh C\306\260\341\273\235ng H\303\263a|M\341\272\243nh t\306\260\341\273\233ng|NguyenTrai's Fragment\n"
    "3|30305|Th\341\273\247y S\306\260 - M\341\272\243nh C\306\260\341\273\235ng H\303\263a|M\341\272\243nh t\306\260\341\273\233ng|NgoQuyen's Fragment\n"
    "3|30306|Ho\303\240ng Kim T\306\260\341\273\233ng Qu\303\242n - M\341\272\243nh C\306\260\341\273\235ng H\303\263a|M\341\272\243nh t\306\260\341\273\233ng|LyThuongKiet's Fragment\n"
    "3|30307|Th\341\272\247n Ti\341\273\205n - M\341\272\243nh C\306\260\341\273\235ng H\303\263a|M\341\272\243nh t\306\260\341\273\233ng|PhamNguLao's Fragment\n"
    "3|30310|C\341\272\247m S\306\260 - M\341\272\243nh C\306\260\341\273\235ng H\303\263a|M\341\272\243nh t\306\260\341\273\233ng|PhamNguLao's Fragment\n"
    "3|30309|Thi\303\252n L\303\264i S\341\273\251 - M\341\272\243nh C\306\260\341\273\235ng H\303\263a|M\341\272\243nh t\306\260\341\273\233ng|LeLoi's Fragment\n"
    "3|30311|Qu\341\272\243n T\306\260\341\273\243ng S\306\260 - M\341\272\243nh C\306\260\341\273\235ng H\303\263a|M\341\272\243nh t\306\260\341\273\233ng|BuiThiXuan's Fragment\n"
    "3|30701|M\341\272\243nh Kim Tinh|M\341\272\243nh t\306\260\341\273\233ng|Nam Quoc Son Ha Fragment\n"
    "3|30702|M\341\272\243nh Th\341\273\247y Tinh|M\341\272\243nh t\306\260\341\273\233ng|Coc Ngam Doat Thuy Fragment\n"
    "3|30703|M\341\272\243nh S\306\241n Tinh|M\341\272\243nh t\306\260\341\273\233ng|Binh Ngo Dai Cao Fragment\n"
    "3|30704|M\341\272\243nh M\341\273\231c Tinh|M\341\272\243nh t\306\260\341\273\233ng|Ngu Binh U Nong Fragment\n"
    "3|30705|M\341\272\243nh Kim Quang Ti\341\273\205n|M\341\272\243nh t\306\260\341\273\233ng|No Kim Fragment\n"
    "3|30706|M\341\272\243nh Thanh M\341\273\231c Ti\341\273\205n|M\341\272\243nh t\306\260\341\273\233ng|No Moc Fragment\n"
    "3|30707|M\341\272\243nh H\303\240n B\304\203ng Ti\341\273\205n|M\341\272\243nh t\306\260\341\273\233ng|No Thuy Fragment\n"
    "3|30708|M\341\272\243nh Li\341\273\207t H\341\273\217a Ti\341\273\205n|M\341\272\243nh t\306\260\341\273\233ng|No Hoa Fragment\n"
    "3|30709|M\341\272\243nh Ho\303\240ng Th\341\273\225 Ti\341\273\205n|M\341\272\243nh t\306\260\341\273\233ng|No Tho Fragment\n"
    "3|30710|M\341\272\243nh H\341\273\217a Tinh|M\341\272\243nh t\306\260\341\273\233ng|Than Cong Oanh Tac Fragment\n"
    "3|30901|Qu\341\272\267ng Tr\303\271ng Luy\341\273\207n|Qu\341\272\267ng|Reroll Pot Equip\n"
    "3|30902|Huy\341\273\201n Thi\341\272\277t|Qu\341\272\267ng|Mystic Iron\n"
    "3|31001|Reroll Pot Chip|Reroll|Reroll Pot Chip\n"
    "3|1000100|V\305\251 Kh\303\255 Th\306\260\341\273\235ng|Trang b\341\273\213|default weapon\n"
    "3|1010100|Gi\303\241p Th\306\260\341\273\235ng|Trang b\341\273\213|default armor\n"
    "3|1020100|M\305\251 Th\306\260\341\273\235ng|Trang b\341\273\213|default helm\n"
    "3|1030100|Gi\303\240y Th\306\260\341\273\235ng|Trang b\341\273\213|default shoes\n"
    "3|1040100|Nh\341\272\253n Th\306\260\341\273\235ng|Trang b\341\273\213|default ring\n"
    "3|1050100|\341\272\244n Th\306\260\341\273\235ng|Trang b\341\273\213|default necklace\n"
    "3|1000101|V\305\251 Kh\303\255 Th\306\260\341\273\235ng|Trang b\341\273\213|Weapon 1\n"
    "3|1000102|V\305\251 Kh\303\255 T\341\273\221t|Trang b\341\273\213|Weapon 1\n"
    "3|1000103|V\305\251 Kh\303\255 Hi\341\272\277m|Trang b\341\273\213|Weapon 1\n"
    "3|1000104|V\305\251 Kh\303\255 S\341\273\255 Thi|Trang b\341\273\213|Weapon 1\n"
    "3|1000105|V\305\251 Kh\303\255 Huy\341\273\201n Tho\341\272\241i|Trang b\341\273\213|Weapon 1\n"
    "3|1000201|V\305\251 Kh\303\255 Th\306\260\341\273\235ng|Trang b\341\273\213|Weapon 2\n"
    "3|1000202|V\305\251 Kh\303\255 T\341\273\221t|Trang b\341\273\213|Weapon 2\n"
    "3|1000203|V\305\251 Kh\303\255 Hi\341\272\277m|Trang b\341\273\213|Weapon 2\n"
    "3|1000204|V\305\251 Kh\303\255 S\341\273\255 Thi|Trang b\341\273\213|Weapon 2\n"
    "3|1000205|V\305\251 Kh\303\255 Huy\341\273\201n Tho\341\272\241i|Trang b\341\273\213|Weapon 2\n"
    "3|1000301|V\305\251 Kh\303\255 Th\306\260\341\273\235ng|Trang b\341\273\213|Weapon 3\n"
    "3|1000302|V\305\251 Kh\303\255 T\341\273\221t|Trang b\341\273\213|Weapon 3\n"
    "3|1000303|V\305\251 Kh\303\255 Hi\341\272\277m|Trang b\341\273\213|Weapon 3\n"
    "3|1000304|V\305\251 Kh\303\255 S\341\273\255 Thi|Trang b\341\273\213|Weapon 3\n"
    "3|1000305|V\305\251 Kh\303\255 Huy\341\273\201n Tho\341\272\241i|Trang b\341\273\213|Weapon 3\n"
    "3|1000401|V\305\251 Kh\303\255 Th\306\260\341\273\235ng|Trang b\341\273\213|Weapon 4\n"
    "3|1000402|V\305\251 Kh\303\255 T\341\273\221t|Trang b\341\273\213|Weapon 4\n"
    "3|1000403|V\305\251 Kh\303\255 Hi\341\272\277m|Trang b\341\273\213|Weapon 4\n"
    "3|1000404|V\305\251 Kh\303\255 S\341\273\255 Thi|Trang b\341\273\213|Weapon 4\n"
    "3|1000405|V\305\251 Kh\303\255 Huy\341\273\201n Tho\341\272\241i|Trang b\341\273\213|Weapon 4\n"
    "3|1000406|V\305\251 Kh\303\255 T\341\273\221i Th\306\260\341\273\243ng|Trang b\341\273\213|Weapon 4\n"
    "3|1000407|V\305\251 Kh\303\255 Th\341\272\247n Th\303\241nh|Trang b\341\273\213|Weapon 4\n"
    "3|1000501|V\305\251 Kh\303\255 Th\306\260\341\273\235ng|Trang b\341\273\213|Weapon 5\n"
    "3|1000502|V\305\251 Kh\303\255 T\341\273\221t|Trang b\341\273\213|Weapon 5\n"
    "3|1000503|V\305\251 Kh\303\255 Hi\341\272\277m|Trang b\341\273\213|Weapon 5\n"
    "3|1000504|V\305\251 Kh\303\255 S\341\273\255 Thi|Trang b\341\273\213|Weapon 5\n"
    "3|1000505|V\305\251 Kh\303\255 Huy\341\273\201n Tho\341\272\241i|Trang b\341\273\213|Weapon 5\n"
    "3|1000506|V\305\251 Kh\303\255 T\341\273\221i Th\306\260\341\273\243ng|Trang b\341\273\213|Weapon 5\n"
    "3|1000507|V\305\251 Kh\303\255 Th\341\272\247n Th\303\241nh|Trang b\341\273\213|Weapon 5\n"
    "3|1000601|V\305\251 Kh\303\255 Th\306\260\341\273\235ng|Trang b\341\273\213|Weapon 6\n"
    "3|1000602|V\305\251 Kh\303\255 T\341\273\221t|Trang b\341\273\213|Weapon 6\n"
    "3|1000603|V\305\251 Kh\303\255 Hi\341\272\277m|Trang b\341\273\213|Weapon 6\n"
    "3|1000604|V\305\251 Kh\303\255 S\341\273\255 Thi|Trang b\341\273\213|Weapon 6\n"
    "3|1000605|V\305\251 Kh\303\255 Huy\341\273\201n Tho\341\272\241i|Trang b\341\273\213|Weapon 6\n"
    "3|1000606|V\305\251 Kh\303\255 T\341\273\221i Th\306\260\341\273\243ng|Trang b\341\273\213|Weapon 6\n"
    "3|1000607|V\305\251 Kh\303\255 Th\341\272\247n Th\303\241nh|Trang b\341\273\213|Weapon 6\n"
    "3|1000701|V\305\251 Kh\303\255 Th\306\260\341\273\235ng|Trang b\341\273\213|Weapon 7\n"
    "3|1000702|V\305\251 Kh\303\255 T\341\273\221t|Trang b\341\273\213|Weapon 7\n"
    "3|1000703|V\305\251 Kh\303\255 Hi\341\272\277m|Trang b\341\273\213|Weapon 7\n"
    "3|1000704|V\305\251 Kh\303\255 S\341\273\255 Thi|Trang b\341\273\213|Weapon 7\n"
    "3|1000705|V\305\251 Kh\303\255 Huy\341\273\201n Tho\341\272\241i|Trang b\341\273\213|Weapon 7\n"
    "3|1000706|V\305\251 Kh\303\255 T\341\273\221i Th\306\260\341\273\243ng|Trang b\341\273\213|Weapon 7\n"
    "3|1000707|V\305\251 Kh\303\255 Th\341\272\247n Th\303\241nh|Trang b\341\273\213|Weapon 7\n"
    "3|1010101|Gi\303\241p Th\306\260\341\273\235ng|Trang b\341\273\213|Armor 1\n"
    "3|1010102|Gi\303\241p T\341\273\221t|Trang b\341\273\213|Armor 1\n"
    "3|1010103|Gi\303\241p Hi\341\272\277m|Trang b\341\273\213|Armor 1\n"
    "3|1010104|Gi\303\241p S\341\273\255 Thi|Trang b\341\273\213|Armor 1\n"
    "3|1010105|Gi\303\241p Huy\341\273\201n Tho\341\272\241i|Trang b\341\273\213|Armor 1\n"
    "3|1010201|Gi\303\241p Th\306\260\341\273\235ng|Trang b\341\273\213|Armor 2\n"
    "3|1010202|Gi\303\241p T\341\273\221t|Trang b\341\273\213|Armor 2\n"
    "3|1010203|Gi\303\241p Hi\341\272\277m|Trang b\341\273\213|Armor 2\n"
    "3|1010204|Gi\303\241p S\341\273\255 Thi|Trang b\341\273\213|Armor 2\n"
    "3|1010205|Gi\303\241p Huy\341\273\201n Tho\341\272\241i|Trang b\341\273\213|Armor 2\n"
    "3|1010301|Gi\303\241p Th\306\260\341\273\235ng|Trang b\341\273\213|Armor 3\n"
    "3|1010302|Gi\303\241p T\341\273\221t|Trang b\341\273\213|Armor 3\n"
    "3|1010303|Gi\303\241p Hi\341\272\277m|Trang b\341\273\213|Armor 3\n"
    "3|1010304|Gi\303\241p S\341\273\255 Thi|Trang b\341\273\213|Armor 3\n"
    "3|1010305|Gi\303\241p Huy\341\273\201n Tho\341\272\241i|Trang b\341\273\213|Armor 3\n"
    "3|1010401|Gi\303\241p Th\306\260\341\273\235ng|Trang b\341\273\213|Armor 4\n"
    "3|1010402|Gi\303\241p T\341\273\221t|Trang b\341\273\213|Armor 4\n"
    "3|1010403|Gi\303\241p Hi\341\272\277m|Trang b\341\273\213|Armor 4\n"
    "3|1010404|Gi\303\241p S\341\273\255 Thi|Trang b\341\273\213|Armor 4\n"
    "3|1010405|Gi\303\241p Huy\341\273\201n Tho\341\272\241i|Trang b\341\273\213|Armor 4\n"
    "3|1010406|Gi\303\241p T\341\273\221i Th\306\260\341\273\243ng|Trang b\341\273\213|Armor 4\n"
    "3|1010407|Gi\303\241p Th\341\272\247n Th\303\241nh|Trang b\341\273\213|Armor 4\n"
    "3|1010501|Gi\303\241p Th\306\260\341\273\235ng|Trang b\341\273\213|Armor 5\n"
    "3|1010502|Gi\303\241p T\341\273\221t|Trang b\341\273\213|Armor 5\n"
    "3|1010503|Gi\303\241p Hi\341\272\277m|Trang b\341\273\213|Armor 5\n"
    "3|1010504|Gi\303\241p S\341\273\255 Thi|Trang b\341\273\213|Armor 5\n"
    "3|1010505|Gi\303\241p Huy\341\273\201n Tho\341\272\241i|Trang b\341\273\213|Armor 5\n"
    "3|1010506|Gi\303\241p T\341\273\221i Th\306\260\341\273\243ng|Trang b\341\273\213|Armor 5\n"
    "3|1010507|Gi\303\241p Th\341\272\247n Th\303\241nh|Trang b\341\273\213|Armor 5\n"
    "3|1010601|Gi\303\241p Th\306\260\341\273\235ng|Trang b\341\273\213|Armor 6\n"
    "3|1010602|Gi\303\241p T\341\273\221t|Trang b\341\273\213|Armor 6\n"
    "3|1010603|Gi\303\241p Hi\341\272\277m|Trang b\341\273\213|Armor 6\n"
    "3|1010604|Gi\303\241p S\341\273\255 Thi|Trang b\341\273\213|Armor 6\n"
    "3|1010605|Gi\303\241p Huy\341\273\201n Tho\341\272\241i|Trang b\341\273\213|Armor 6\n"
    "3|1010606|Gi\303\241p T\341\273\221i Th\306\260\341\273\243ng|Trang b\341\273\213|Armor 6\n"
    "3|1010607|Gi\303\241p Th\341\272\247n Th\303\241nh|Trang b\341\273\213|Armor 6\n"
    "3|1010701|Gi\303\241p Th\306\260\341\273\235ng|Trang b\341\273\213|Armor 7\n"
    "3|1010702|Gi\303\241p T\341\273\221t|Trang b\341\273\213|Armor 7\n"
    "3|1010703|Gi\303\241p Hi\341\272\277m|Trang b\341\273\213|Armor 7\n"
    "3|1010704|Gi\303\241p S\341\273\255 Thi|Trang b\341\273\213|Armor 7\n"
    "3|1010705|Gi\303\241p Huy\341\273\201n Tho\341\272\241i|Trang b\341\273\213|Armor 7\n"
    "3|1010706|Gi\303\241p T\341\273\221i Th\306\260\341\273\243ng|Trang b\341\273\213|Armor 7\n"
    "3|1010707|Gi\303\241p Th\341\272\247n Th\303\241nh|Trang b\341\273\213|Armor 7\n"
    "3|1020101|M\305\251 Th\306\260\341\273\235ng|Trang b\341\273\213|Helm 1\n"
    "3|1020102|M\305\251 T\341\273\221t|Trang b\341\273\213|Helm 1\n"
    "3|1020103|M\305\251 Hi\341\272\277m|Trang b\341\273\213|Helm 1\n"
    "3|1020104|M\305\251 S\341\273\255 Thi|Trang b\341\273\213|Helm 1\n"
    "3|1020105|M\305\251 Huy\341\273\201n Tho\341\272\241i|Trang b\341\273\213|Helm 1\n"
    "3|1020201|M\305\251 Th\306\260\341\273\235ng|Trang b\341\273\213|Helm 2\n"
    "3|1020202|M\305\251 T\341\273\221t|Trang b\341\273\213|Helm 2\n"
    "3|1020203|M\305\251 Hi\341\272\277m|Trang b\341\273\213|Helm 2\n"
    "3|1020204|M\305\251 S\341\273\255 Thi|Trang b\341\273\213|Helm 2\n"
    "3|1020205|M\305\251 Huy\341\273\201n Tho\341\272\241i|Trang b\341\273\213|Helm 2\n"
    "3|1020301|M\305\251 Th\306\260\341\273\235ng|Trang b\341\273\213|Helm 3\n"
    "3|1020302|M\305\251 T\341\273\221t|Trang b\341\273\213|Helm 3\n"
    "3|1020303|M\305\251 Hi\341\272\277m|Trang b\341\273\213|Helm 3\n"
    "3|1020304|M\305\251 S\341\273\255 Thi|Trang b\341\273\213|Helm 3\n"
    "3|1020305|M\305\251 Huy\341\273\201n Tho\341\272\241i|Trang b\341\273\213|Helm 3\n"
    "3|1020401|M\305\251 Th\306\260\341\273\235ng|Trang b\341\273\213|Helm 4\n"
    "3|1020402|M\305\251 T\341\273\221t|Trang b\341\273\213|Helm 4\n"
    "3|1020403|M\305\251 Hi\341\272\277m|Trang b\341\273\213|Helm 4\n"
    "3|1020404|M\305\251 S\341\273\255 Thi|Trang b\341\273\213|Helm 4\n"
    "3|1020405|M\305\251 Huy\341\273\201n Tho\341\272\241i|Trang b\341\273\213|Helm 4\n"
    "3|1020406|M\305\251 T\341\273\221i Th\306\260\341\273\243ng|Trang b\341\273\213|Helm 4\n"
    "3|1020407|M\305\251 Th\341\272\247n Th\303\241nh|Trang b\341\273\213|Helm 4\n"
    "3|1020501|M\305\251 Th\306\260\341\273\235ng|Trang b\341\273\213|Helm 5\n"
    "3|1020502|M\305\251 T\341\273\221t|Trang b\341\273\213|Helm 5\n"
    "3|1020503|M\305\251 Hi\341\272\277m|Trang b\341\273\213|Helm 5\n"
    "3|1020504|M\305\251 S\341\273\255 Thi|Trang b\341\273\213|Helm 5\n"
    "3|1020505|M\305\251 Huy\341\273\201n Tho\341\272\241i|Trang b\341\273\213|Helm 5\n"
    "3|1020506|M\305\251 T\341\273\221i Th\306\260\341\273\243ng|Trang b\341\273\213|Helm 5\n"
    "3|1020507|M\305\251 Th\341\272\247n Th\303\241nh|Trang b\341\273\213|Helm 5\n"
    "3|1020601|M\305\251 Th\306\260\341\273\235ng|Trang b\341\273\213|Helm 6\n"
    "3|1020602|M\305\251 T\341\273\221t|Trang b\341\273\213|Helm 6\n"
    "3|1020603|M\305\251 Hi\341\272\277m|Trang b\341\273\213|Helm 6\n"
    "3|1020604|M\305\251 S\341\273\255 Thi|Trang b\341\273\213|Helm 6\n"
    "3|1020605|M\305\251 Huy\341\273\201n Tho\341\272\241i|Trang b\341\273\213|Helm 6\n"
    "3|1020606|M\305\251 T\341\273\221i Th\306\260\341\273\243ng|Trang b\341\273\213|Helm 6\n"
    "3|1020607|M\305\251 Th\341\272\247n Th\303\241nh|Trang b\341\273\213|Helm 6\n"
    "3|1020701|M\305\251 Th\306\260\341\273\235ng|Trang b\341\273\213|Helm 7\n"
    "3|1020702|M\305\251 T\341\273\221t|Trang b\341\273\213|Helm 7\n"
    "3|1020703|M\305\251 Hi\341\272\277m|Trang b\341\273\213|Helm 7\n"
    "3|1020704|M\305\251 S\341\273\255 Thi|Trang b\341\273\213|Helm 7\n"
    "3|1020705|M\305\251 Huy\341\273\201n Tho\341\272\241i|Trang b\341\273\213|Helm 7\n"
    "3|1020706|M\305\251 T\341\273\221i Th\306\260\341\273\243ng|Trang b\341\273\213|Helm 7\n"
    "3|1020707|M\305\251 Th\341\272\247n Th\303\241nh|Trang b\341\273\213|Helm 7\n"
    "3|1030101|Gi\303\240y Th\306\260\341\273\235ng|Trang b\341\273\213|Shoes 1\n"
    "3|1030102|Gi\303\240y T\341\273\221t|Trang b\341\273\213|Shoes 1\n"
    "3|1030103|Gi\303\240y Hi\341\272\277m|Trang b\341\273\213|Shoes 1\n"
    "3|1030104|Gi\303\240y S\341\273\255 Thi|Trang b\341\273\213|Shoes 1\n"
    "3|1030105|Gi\303\240y Huy\341\273\201n Tho\341\272\241i|Trang b\341\273\213|Shoes 1\n"
    "3|1030201|Gi\303\240y Th\306\260\341\273\235ng|Trang b\341\273\213|Shoes 2\n"
    "3|1030202|Gi\303\240y T\341\273\221t|Trang b\341\273\213|Shoes 2\n"
    "3|1030203|Gi\303\240y Hi\341\272\277m|Trang b\341\273\213|Shoes 2\n"
    "3|1030204|Gi\303\240y S\341\273\255 Thi|Trang b\341\273\213|Shoes 2\n"
    "3|1030205|Gi\303\240y Huy\341\273\201n Tho\341\272\241i|Trang b\341\273\213|Shoes 2\n"
    "3|1030301|Gi\303\240y Th\306\260\341\273\235ng|Trang b\341\273\213|Shoes 3\n"
    "3|1030302|Gi\303\240y T\341\273\221t|Trang b\341\273\213|Shoes 3\n"
    "3|1030303|Gi\303\240y Hi\341\272\277m|Trang b\341\273\213|Shoes 3\n"
    "3|1030304|Gi\303\240y S\341\273\255 Thi|Trang b\341\273\213|Shoes 3\n"
    "3|1030305|Gi\303\240y Huy\341\273\201n Tho\341\272\241i|Trang b\341\273\213|Shoes 3\n"
    "3|1030401|Gi\303\240y Th\306\260\341\273\235ng|Trang b\341\273\213|Shoes 4\n"
    "3|1030402|Gi\303\240y T\341\273\221t|Trang b\341\273\213|Shoes 4\n"
    "3|1030403|Gi\303\240y Hi\341\272\277m|Trang b\341\273\213|Shoes 4\n"
    "3|1030404|Gi\303\240y S\341\273\255 Thi|Trang b\341\273\213|Shoes 4\n"
    "3|1030405|Gi\303\240y Huy\341\273\201n Tho\341\272\241i|Trang b\341\273\213|Shoes 4\n"
    "3|1030406|Gi\303\240y T\341\273\221i Th\306\260\341\273\243ng|Trang b\341\273\213|Shoes 4\n"
    "3|1030407|Gi\303\240y Th\341\272\247n Th\303\241nh|Trang b\341\273\213|Shoes 4\n"
    "3|1030501|Gi\303\240y Th\306\260\341\273\235ng|Trang b\341\273\213|Shoes 5\n"
    "3|1030502|Gi\303\240y T\341\273\221t|Trang b\341\273\213|Shoes 5\n"
    "3|1030503|Gi\303\240y Hi\341\272\277m|Trang b\341\273\213|Shoes 5\n"
    "3|1030504|Gi\303\240y S\341\273\255 Thi|Trang b\341\273\213|Shoes 5\n"
    "3|1030505|Gi\303\240y Huy\341\273\201n Tho\341\272\241i|Trang b\341\273\213|Shoes 5\n"
    "3|1030506|Gi\303\240y T\341\273\221i Th\306\260\341\273\243ng|Trang b\341\273\213|Shoes 5\n"
    "3|1030507|Gi\303\240y Th\341\272\247n Th\303\241nh|Trang b\341\273\213|Shoes 5\n"
    "3|1030601|Gi\303\240y Th\306\260\341\273\235ng|Trang b\341\273\213|Shoes 6\n"
    "3|1030602|Gi\303\240y T\341\273\221t|Trang b\341\273\213|Shoes 6\n"
    "3|1030603|Gi\303\240y Hi\341\272\277m|Trang b\341\273\213|Shoes 6\n"
    "3|1030604|Gi\303\240y S\341\273\255 Thi|Trang b\341\273\213|Shoes 6\n"
    "3|1030605|Gi\303\240y Huy\341\273\201n Tho\341\272\241i|Trang b\341\273\213|Shoes 6\n"
    "3|1030606|Gi\303\240y T\341\273\221i Th\306\260\341\273\243ng|Trang b\341\273\213|Shoes 6\n"
    "3|1030607|Gi\303\240y Th\341\272\247n Th\303\241nh|Trang b\341\273\213|Shoes 6\n"
    "3|1030701|Gi\303\240y Th\306\260\341\273\235ng|Trang b\341\273\213|Shoes 7\n"
    "3|1030702|Gi\303\240y T\341\273\221t|Trang b\341\273\213|Shoes 7\n"
    "3|1030703|Gi\303\240y Hi\341\272\277m|Trang b\341\273\213|Shoes 7\n"
    "3|1030704|Gi\303\240y S\341\273\255 Thi|Trang b\341\273\213|Shoes 7\n"
    "3|1030705|Gi\303\240y Huy\341\273\201n Tho\341\272\241i|Trang b\341\273\213|Shoes 7\n"
    "3|1030706|Gi\303\240y T\341\273\221i Th\306\260\341\273\243ng|Trang b\341\273\213|Shoes 7\n"
    "3|1030707|Gi\303\240y Th\341\272\247n Th\303\241nh|Trang b\341\273\213|Shoes 7\n"
    "3|1040101|Nh\341\272\253n Th\306\260\341\273\235ng|Trang b\341\273\213|Ring 1\n"
    "3|1040102|Nh\341\272\253n T\341\273\221t|Trang b\341\273\213|Ring 1\n"
    "3|1040103|Nh\341\272\253n Hi\341\272\277m|Trang b\341\273\213|Ring 1\n"
    "3|1040104|Nh\341\272\253n S\341\273\255 Thi|Trang b\341\273\213|Ring 1\n"
    "3|1040105|Nh\341\272\253n Huy\341\273\201n Tho\341\272\241i|Trang b\341\273\213|Ring 1\n"
    "3|1040201|Nh\341\272\253n Th\306\260\341\273\235ng|Trang b\341\273\213|Ring 2\n"
    "3|1040202|Nh\341\272\253n T\341\273\221t|Trang b\341\273\213|Ring 2\n"
    "3|1040203|Nh\341\272\253n Hi\341\272\277m|Trang b\341\273\213|Ring 2\n"
    "3|1040204|Nh\341\272\253n S\341\273\255 Thi|Trang b\341\273\213|Ring 2\n"
    "3|1040205|Nh\341\272\253n Huy\341\273\201n Tho\341\272\241i|Trang b\341\273\213|Ring 2\n"
    "3|1040301|Nh\341\272\253n Th\306\260\341\273\235ng|Trang b\341\273\213|Ring 3\n"
    "3|1040302|Nh\341\272\253n T\341\273\221t|Trang b\341\273\213|Ring 3\n"
    "3|1040303|Nh\341\272\253n Hi\341\272\277m|Trang b\341\273\213|Ring 3\n"
    "3|1040304|Nh\341\272\253n S\341\273\255 Thi|Trang b\341\273\213|Ring 3\n"
    "3|1040305|Nh\341\272\253n Huy\341\273\201n Tho\341\272\241i|Trang b\341\273\213|Ring 3\n"
    "3|1040401|Nh\341\272\253n Th\306\260\341\273\235ng|Trang b\341\273\213|Ring 4\n"
    "3|1040402|Nh\341\272\253n T\341\273\221t|Trang b\341\273\213|Ring 4\n"
    "3|1040403|Nh\341\272\253n Hi\341\272\277m|Trang b\341\273\213|Ring 4\n"
    "3|1040404|Nh\341\272\253n S\341\273\255 Thi|Trang b\341\273\213|Ring 4\n"
    "3|1040405|Nh\341\272\253n Huy\341\273\201n Tho\341\272\241i|Trang b\341\273\213|Ring 4\n"
    "3|1040406|Nh\341\272\253n T\341\273\221i Th\306\260\341\273\243ng|Trang b\341\273\213|Ring 4\n"
    "3|1040407|Nh\341\272\253n Th\341\272\247n Th\303\241nh|Trang b\341\273\213|Ring 4\n"
    "3|1040501|Nh\341\272\253n Th\306\260\341\273\235ng|Trang b\341\273\213|Ring 5\n"
    "3|1040502|Nh\341\272\253n T\341\273\221t|Trang b\341\273\213|Ring 5\n"
    "3|1040503|Nh\341\272\253n Hi\341\272\277m|Trang b\341\273\213|Ring 5\n"
    "3|1040504|Nh\341\272\253n S\341\273\255 Thi|Trang b\341\273\213|Ring 5\n"
    "3|1040505|Nh\341\272\253n Huy\341\273\201n Tho\341\272\241i|Trang b\341\273\213|Ring 5\n"
    "3|1040506|Nh\341\272\253n T\341\273\221i Th\306\260\341\273\243ng|Trang b\341\273\213|Ring 5\n"
    "3|1040507|Nh\341\272\253n Th\341\272\247n Th\303\241nh|Trang b\341\273\213|Ring 5\n"
    "3|1040601|Nh\341\272\253n Th\306\260\341\273\235ng|Trang b\341\273\213|Ring 6\n"
    "3|1040602|Nh\341\272\253n T\341\273\221t|Trang b\341\273\213|Ring 6\n"
    "3|1040603|Nh\341\272\253n Hi\341\272\277m|Trang b\341\273\213|Ring 6\n"
    "3|1040604|Nh\341\272\253n S\341\273\255 Thi|Trang b\341\273\213|Ring 6\n"
    "3|1040605|Nh\341\272\253n Huy\341\273\201n Tho\341\272\241i|Trang b\341\273\213|Ring 6\n"
    "3|1040606|Nh\341\272\253n T\341\273\221i Th\306\260\341\273\243ng|Trang b\341\273\213|Ring 6\n"
    "3|1040607|Nh\341\272\253n Th\341\272\247n Th\303\241nh|Trang b\341\273\213|Ring 6\n"
    "3|1040701|Nh\341\272\253n Th\306\260\341\273\235ng|Trang b\341\273\213|Ring 7\n"
    "3|1040702|Nh\341\272\253n T\341\273\221t|Trang b\341\273\213|Ring 7\n"
    "3|1040703|Nh\341\272\253n Hi\341\272\277m|Trang b\341\273\213|Ring 7\n"
    "3|1040704|Nh\341\272\253n S\341\273\255 Thi|Trang b\341\273\213|Ring 7\n"
    "3|1040705|Nh\341\272\253n Huy\341\273\201n Tho\341\272\241i|Trang b\341\273\213|Ring 7\n"
    "3|1040706|Nh\341\272\253n T\341\273\221i Th\306\260\341\273\243ng|Trang b\341\273\213|Ring 7\n"
    "3|1040707|Nh\341\272\253n Th\341\272\247n Th\303\241nh|Trang b\341\273\213|Ring 7\n"
    "3|1050101|\341\272\244n Th\306\260\341\273\235ng|Trang b\341\273\213|Necklace 1\n"
    "3|1050102|\341\272\244n T\341\273\221t|Trang b\341\273\213|Necklace 1\n"
    "3|1050103|\341\272\244n Hi\341\272\277m|Trang b\341\273\213|Necklace 1\n"
    "3|1050104|\341\272\244n S\341\273\255 Thi|Trang b\341\273\213|Necklace 1\n"
    "3|1050105|\341\272\244n Huy\341\273\201n Tho\341\272\241i|Trang b\341\273\213|Necklace 1\n"
    "3|1050201|\341\272\244n Th\306\260\341\273\235ng|Trang b\341\273\213|Necklace 2\n"
    "3|1050202|\341\272\244n T\341\273\221t|Trang b\341\273\213|Necklace 2\n"
    "3|1050203|\341\272\244n Hi\341\272\277m|Trang b\341\273\213|Necklace 2\n"
    "3|1050204|\341\272\244n S\341\273\255 Thi|Trang b\341\273\213|Necklace 2\n"
    "3|1050205|\341\272\244n Huy\341\273\201n Tho\341\272\241i|Trang b\341\273\213|Necklace 2\n"
    "3|1050301|\341\272\244n Th\306\260\341\273\235ng|Trang b\341\273\213|Necklace 3\n"
    "3|1050302|\341\272\244n T\341\273\221t|Trang b\341\273\213|Necklace 3\n"
    "3|1050303|\341\272\244n Hi\341\272\277m|Trang b\341\273\213|Necklace 3\n"
    "3|1050304|\341\272\244n S\341\273\255 Thi|Trang b\341\273\213|Necklace 3\n"
    "3|1050305|\341\272\244n Huy\341\273\201n Tho\341\272\241i|Trang b\341\273\213|Necklace 3\n"
    "3|1050401|\341\272\244n Th\306\260\341\273\235ng|Trang b\341\273\213|Necklace 4\n"
    "3|1050402|\341\272\244n T\341\273\221t|Trang b\341\273\213|Necklace 4\n"
    "3|1050403|\341\272\244n Hi\341\272\277m|Trang b\341\273\213|Necklace 4\n"
    "3|1050404|\341\272\244n S\341\273\255 Thi|Trang b\341\273\213|Necklace 4\n"
    "3|1050405|\341\272\244n Huy\341\273\201n Tho\341\272\241i|Trang b\341\273\213|Necklace 4\n"
    "3|1050406|\341\272\244n T\341\273\221i Th\306\260\341\273\243ng|Trang b\341\273\213|Necklace 4\n"
    "3|1050407|\341\272\244n Th\341\272\247n Th\303\241nh|Trang b\341\273\213|Necklace 4\n"
    "3|1050501|\341\272\244n Th\306\260\341\273\235ng|Trang b\341\273\213|Necklace 5\n"
    "3|1050502|\341\272\244n T\341\273\221t|Trang b\341\273\213|Necklace 5\n"
    "3|1050503|\341\272\244n Hi\341\272\277m|Trang b\341\273\213|Necklace 5\n"
    "3|1050504|\341\272\244n S\341\273\255 Thi|Trang b\341\273\213|Necklace 5\n"
    "3|1050505|\341\272\244n Huy\341\273\201n Tho\341\272\241i|Trang b\341\273\213|Necklace 5\n"
    "3|1050506|\341\272\244n T\341\273\221i Th\306\260\341\273\243ng|Trang b\341\273\213|Necklace 5\n"
    "3|1050507|\341\272\244n Th\341\272\247n Th\303\241nh|Trang b\341\273\213|Necklace 5\n"
    "3|1050601|\341\272\244n Th\306\260\341\273\235ng|Trang b\341\273\213|Necklace 6\n"
    "3|1050602|\341\272\244n T\341\273\221t|Trang b\341\273\213|Necklace 6\n"
    "3|1050603|\341\272\244n Hi\341\272\277m|Trang b\341\273\213|Necklace 6\n"
    "3|1050604|\341\272\244n S\341\273\255 Thi|Trang b\341\273\213|Necklace 6\n"
    "3|1050605|\341\272\244n Huy\341\273\201n Tho\341\272\241i|Trang b\341\273\213|Necklace 6\n"
    "3|1050606|\341\272\244n T\341\273\221i Th\306\260\341\273\243ng|Trang b\341\273\213|Necklace 6\n"
    "3|1050607|\341\272\244n Th\341\272\247n Th\303\241nh|Trang b\341\273\213|Necklace 6\n"
    "3|1050701|\341\272\244n Th\306\260\341\273\235ng|Trang b\341\273\213|Necklace 7\n"
    "3|1050702|\341\272\244n T\341\273\221t|Trang b\341\273\213|Necklace 7\n"
    "3|1050703|\341\272\244n Hi\341\272\277m|Trang b\341\273\213|Necklace 7\n"
    "3|1050704|\341\272\244n S\341\273\255 Thi|Trang b\341\273\213|Necklace 7\n"
    "3|1050705|\341\272\244n Huy\341\273\201n Tho\341\272\241i|Trang b\341\273\213|Necklace 7\n"
    "3|1050706|\341\272\244n T\341\273\221i Th\306\260\341\273\243ng|Trang b\341\273\213|Necklace 7\n"
    "3|1050707|\341\272\244n Th\341\272\247n Th\303\241nh|Trang b\341\273\213|Necklace 7\n"
    "3|110001|Linh V\341\272\255t - V\305\251 Kh\303\255|Linh v\341\272\255t|Chip Weapon\n"
    "3|110002|Linh V\341\272\255t - V\305\251 Kh\303\255|Linh v\341\272\255t|Chip Weapon\n"
    "3|110003|Linh V\341\272\255t - V\305\251 Kh\303\255|Linh v\341\272\255t|Chip Weapon\n"
    "3|110004|Linh V\341\272\255t - V\305\251 Kh\303\255|Linh v\341\272\255t|Chip Weapon\n"
    "3|110005|Linh V\341\272\255t - V\305\251 Kh\303\255|Linh v\341\272\255t|Chip Weapon\n"
    "3|110006|Linh V\341\272\255t - V\305\251 Kh\303\255|Linh v\341\272\255t|Chip Weapon\n"
    "3|110007|Linh V\341\272\255t - V\305\251 Kh\303\255|Linh v\341\272\255t|Chip Weapon\n"
    "3|110101|Linh V\341\272\255t - Gi\303\241p|Linh v\341\272\255t|Chip Armor\n"
    "3|110102|Linh V\341\272\255t - Gi\303\241p|Linh v\341\272\255t|Chip Armor\n"
    "3|110103|Linh V\341\272\255t - Gi\303\241p|Linh v\341\272\255t|Chip Armor\n"
    "3|110104|Linh V\341\272\255t - Gi\303\241p|Linh v\341\272\255t|Chip Armor\n"
    "3|110105|Linh V\341\272\255t - Gi\303\241p|Linh v\341\272\255t|Chip Armor\n"
    "3|110106|Linh V\341\272\255t - Gi\303\241p|Linh v\341\272\255t|Chip Armor\n"
    "3|110107|Linh V\341\272\255t - Gi\303\241p|Linh v\341\272\255t|Chip Armor\n"
    "3|110201|Linh V\341\272\255t - M\305\251|Linh v\341\272\255t|Chip Helm\n"
    "3|110202|Linh V\341\272\255t - M\305\251|Linh v\341\272\255t|Chip Helm\n"
    "3|110203|Linh V\341\272\255t - M\305\251|Linh v\341\272\255t|Chip Helm\n"
    "3|110204|Linh V\341\272\255t - M\305\251|Linh v\341\272\255t|Chip Helm\n"
    "3|110205|Linh V\341\272\255t - M\305\251|Linh v\341\272\255t|Chip Helm\n"
    "3|110206|Linh V\341\272\255t - M\305\251|Linh v\341\272\255t|Chip Helm\n"
    "3|110207|Linh V\341\272\255t - M\305\251|Linh v\341\272\255t|Chip Helm\n"
    "3|110301|Linh V\341\272\255t - Gi\303\240y|Linh v\341\272\255t|Chip Shoes\n"
    "3|110302|Linh V\341\272\255t - Gi\303\240y|Linh v\341\272\255t|Chip Shoes\n"
    "3|110303|Linh V\341\272\255t - Gi\303\240y|Linh v\341\272\255t|Chip Shoes\n"
    "3|110304|Linh V\341\272\255t - Gi\303\240y|Linh v\341\272\255t|Chip Shoes\n"
    "3|110305|Linh V\341\272\255t - Gi\303\240y|Linh v\341\272\255t|Chip Shoes\n"
    "3|110306|Linh V\341\272\255t - Gi\303\240y|Linh v\341\272\255t|Chip Shoes\n"
    "3|110307|Linh V\341\272\255t - Gi\303\240y|Linh v\341\272\255t|Chip Shoes\n"
    "3|110401|Linh V\341\272\255t - Nh\341\272\253n|Linh v\341\272\255t|Chip Ring\n"
    "3|110402|Linh V\341\272\255t - Nh\341\272\253n|Linh v\341\272\255t|Chip Ring\n"
    "3|110403|Linh V\341\272\255t - Nh\341\272\253n|Linh v\341\272\255t|Chip Ring\n"
    "3|110404|Linh V\341\272\255t - Nh\341\272\253n|Linh v\341\272\255t|Chip Ring\n"
    "3|110405|Linh V\341\272\255t - Nh\341\272\253n|Linh v\341\272\255t|Chip Ring\n"
    "3|110406|Linh V\341\272\255t - Nh\341\272\253n|Linh v\341\272\255t|Chip Ring\n"
    "3|110407|Linh V\341\272\255t - Nh\341\272\253n|Linh v\341\272\255t|Chip Ring\n"
    "3|110501|Linh V\341\272\255t - D\303\242y Chuy\341\273\201n|Linh v\341\272\255t|Chip Necklace\n"
    "3|110502|Linh V\341\272\255t - D\303\242y Chuy\341\273\201n|Linh v\341\272\255t|Chip Necklace\n"
    "3|110503|Linh V\341\272\255t - D\303\242y Chuy\341\273\201n|Linh v\341\272\255t|Chip Necklace\n"
    "3|110504|Linh V\341\272\255t - D\303\242y Chuy\341\273\201n|Linh v\341\272\255t|Chip Necklace\n"
    "3|110505|Linh V\341\272\255t - D\303\242y Chuy\341\273\201n|Linh v\341\272\255t|Chip Necklace\n"
    "3|110506|Linh V\341\272\255t - D\303\242y Chuy\341\273\201n|Linh v\341\272\255t|Chip Necklace\n"
    "3|110507|Linh V\341\272\255t - D\303\242y Chuy\341\273\201n|Linh v\341\272\255t|Chip Necklace\n"
    "3|30403|M\341\272\243nh Tr\341\273\221ng \304\220\341\273\223ng|M\341\272\243nh linh v\341\272\255t|Bronze Drum of Command Fragment\n"
    "3|30404|M\341\272\243nh Thu\341\272\255n Thi\303\252n Ki\341\272\277m|M\341\272\243nh linh v\341\272\255t|Sacred Crossbow Trigger Fragment\n"
    "3|30405|M\341\272\243nh Ni\303\252u C\306\241m Th\341\272\241ch Sanh|M\341\272\243nh linh v\341\272\255t|Seal of the Realm Fragment\n"
    "3|30406|M\341\272\243nh \303\201o Gi\303\241p S\341\272\257t Th\303\241nh Gi\303\263ng|M\341\272\243nh linh v\341\272\255t|Hundred-Battle Armour Fragment\n"
    "3|30407|M\341\272\243nh \303\224 Long \304\220ao|M\341\272\243nh linh v\341\272\255t|Tiger Tally Fragment\n"
    "3|30408|M\341\272\243nh C\341\273\235 S\303\241u Ch\341\273\257 V\303\240ng|M\341\272\243nh linh v\341\272\255t|Five-Phase Jade Pendant Fragment\n"
    "3|30409|M\341\272\243nh Binh Th\306\260 Y\341\272\277u L\306\260\341\273\243c|M\341\272\243nh linh v\341\272\255t|Woodblock of the Art of War Fragment\n"
    "3|30410|M\341\272\243nh Chu\303\264ng Quy \304\220i\341\273\201n|M\341\272\243nh linh v\341\272\255t|Bell of the Golden Buffalo Fragment\n"
    "3|30411|M\341\272\243nh S\341\273\253ng T\303\252 R\341\272\275 N\306\260\341\273\233c|M\341\272\243nh linh v\341\272\255t|Water-Parting Rhino Horn Fragment\n"
    "3|30412|M\341\272\243nh \304\220\303\240n Th\341\272\247n Th\341\272\241ch Sanh|M\341\272\243nh linh v\341\272\255t|Thach Sanh's Magic Lute Fragment\n"
    "3|30312|Kim Gi\303\241p H\341\273\225 T\306\260\341\273\233ng - M\341\272\243nh C\306\260\341\273\235ng H\303\263a|M\341\272\243nh t\306\260\341\273\233ng|TranQuangDieu's Fragment\n"
    "14|1|Avatar 1|\341\272\242nh \304\221\341\272\241i di\341\273\207n|1\n"
    "14|2|Avatar 2|\341\272\242nh \304\221\341\272\241i di\341\273\207n|2\n"
    "14|3|Avatar 3|\341\272\242nh \304\221\341\272\241i di\341\273\207n|3\n"
    "14|4|Avatar 4|\341\272\242nh \304\221\341\272\241i di\341\273\207n|2\n"
    "14|5|Avatar 5|\341\272\242nh \304\221\341\272\241i di\341\273\207n|3\n"
    "14|6|Avatar 6|\341\272\242nh \304\221\341\272\241i di\341\273\207n|3\n"
    "14|7|Avatar 7|\341\272\242nh \304\221\341\272\241i di\341\273\207n|2\n"
    "14|9|Avatar 9|\341\272\242nh \304\221\341\272\241i di\341\273\207n|2\n"
    "14|10|Avatar 10|\341\272\242nh \304\221\341\272\241i di\341\273\207n|3\n"
    "14|11|Avatar 11|\341\272\242nh \304\221\341\272\241i di\341\273\207n|2\n"
    "14|9003|Avatar 9003|\341\272\242nh \304\221\341\272\241i di\341\273\207n|5\n"
    "14|9004|Avatar 9004|\341\272\242nh \304\221\341\272\241i di\341\273\207n|5\n"
    "14|9005|Avatar 9005|\341\272\242nh \304\221\341\272\241i di\341\273\207n|5\n"
    "14|9006|Avatar 9006|\341\272\242nh \304\221\341\272\241i di\341\273\207n|4\n"
    "14|9101|Avatar 9101|\341\272\242nh \304\221\341\272\241i di\341\273\207n|5\n"
    "14|9102|Avatar 9102|\341\272\242nh \304\221\341\272\241i di\341\273\207n|5\n"
    "14|9103|Avatar 9103|\341\272\242nh \304\221\341\272\241i di\341\273\207n|4\n"
    "14|9104|Avatar 9104|\341\272\242nh \304\221\341\272\241i di\341\273\207n|3\n"
    "14|9105|Avatar 9105|\341\272\242nh \304\221\341\272\241i di\341\273\207n|4\n"
    "14|12|Avatar 12|\341\272\242nh \304\221\341\272\241i di\341\273\207n|2\n"
    "15|1|Khung 1|Khung h\341\273\223 s\306\241|1\n"
    "15|103|Khung 103|Khung h\341\273\223 s\306\241|5\n"
    "15|104|Khung 104|Khung h\341\273\223 s\306\241|5\n"
    "15|105|Khung 105|Khung h\341\273\223 s\306\241|5\n"
    "15|106|Khung 106|Khung h\341\273\223 s\306\241|4\n"
    "15|201|Khung 201|Khung h\341\273\223 s\306\241|5\n"
    "15|202|Khung 202|Khung h\341\273\223 s\306\241|5\n"
    "15|203|Khung 203|Khung h\341\273\223 s\306\241|5\n"
    "15|204|Khung 204|Khung h\341\273\223 s\306\241|4\n"
    "15|301|Khung 301|Khung h\341\273\223 s\306\241|5\n"
    "15|302|Khung 302|Khung h\341\273\223 s\306\241|5\n"
    "16|101|Th\341\273\221ng So\303\241i Vi\341\273\205n Chinh|Danh hi\341\273\207u|5\n"
    "16|102|Tr\341\272\245n Qu\341\273\221c T\306\260\341\273\233ng Qu\303\242n|Danh hi\341\273\207u|5\n"
    "16|103|B\303\254nh B\341\272\257c T\306\260\341\273\233ng Qu\303\242n|Danh hi\341\273\207u|5\n"
    "16|104|Chinh Ph\341\272\241t T\306\260\341\273\233ng Qu\303\242n|Danh hi\341\273\207u|4\n"
    "16|111|Tr\341\272\241ng Nguy\303\252n|Danh hi\341\273\207u|5\n"
    "16|112|B\341\272\243ng Nh\303\243n|Danh hi\341\273\207u|5\n"
    "16|113|Th\303\241m Hoa|Danh hi\341\273\207u|5\n"
    "16|114|Ho\303\240ng Gi\303\241p|Danh hi\341\273\207u|4\n"
    "16|123|Duy Ng\303\243 \304\220\341\273\231c T\303\264n|Danh hi\341\273\207u|5\n"
    "16|121|Th\341\273\221ng So\303\241i Tranh H\303\271ng|Danh hi\341\273\207u|5\n"
    "16|122|Th\341\273\221ng So\303\241i M\303\271a|Danh hi\341\273\207u|5\n";

typedef struct { int rtype; int rid; char* name; char* cat; char* extra; } NQSHBuyRow;
static NQSHBuyRow* gBuyRows = NULL;
static int gBuyRowCount = 0;
static void load_buy_config(void) {
    if (gBuyRowCount) return;
    int cap = 1024;
    gBuyRows = (NQSHBuyRow*)calloc(cap, sizeof(NQSHBuyRow));
    const char* p = kBuyConfigBlob;
    while (p && *p) {
        const char* nl = strchr(p, '\n');
        size_t len = nl ? (size_t)(nl - p) : strlen(p);
        char* line = (char*)malloc(len + 1);
        memcpy(line, p, len); line[len] = 0;
        char* f[5]; int nf = 0; char* cur = line;
        while (nf < 5) { f[nf++] = cur; char* sep = strchr(cur, '|'); if (!sep) break; *sep = 0; cur = sep + 1; }
        if (nf >= 4 && gBuyRowCount < cap) {
            NQSHBuyRow* r = &gBuyRows[gBuyRowCount++];
            r->rtype = atoi(f[0]);
            r->rid = atoi(f[1]);
            r->name = strdup(f[2]);
            r->cat = strdup(f[3]);
            r->extra = strdup(nf > 4 ? f[4] : "");
        }
        free(line);
        if (!nl) break;
        p = nl + 1;
    }
    LOG(@"buy config rows loaded: %d", gBuyRowCount);
}

typedef struct {
    int id;
    char* name;
    unsigned char cat;
    unsigned char q;
    unsigned char pt;      // PropType (0 equip, 11 gem/chip, others item)
    unsigned char line;    // config Line (number of gear lines / chip line id)
    char* attr;            // config Attributes
    char* attrUp;          // config AttributesUp
} NQSHItemRow;
static NQSHItemRow* gItemRows = NULL;
static int gItemRowCount = 0;
static const char* gItemCatNames[] = {
    "Vũ Khí", "Giáp", "Mũ", "Giày", "Nhẫn", "Ấn", "Linh Vật", "Mảnh Tướng",
    "Mảnh Linh Vật", "Nguyên Liệu", "Bản Vẽ", "Khác"
};
static const char* gQualityNames[] = { "", "Thường", "Tốt", "Hiếm", "Sử Thi", "Huyền Thoại", "Tối Thượng", "Thần Thánh", "Saitama" };

static char* dup_field(const char* start, size_t len) {
    char* out = (char*)malloc(len + 1);
    if (!out) return NULL;
    memcpy(out, start, len); out[len] = 0;
    return out;
}

static void load_catalog_blobs(void) {
    if (gItemRowCount) return;
    int cap = 512;
    gItemRows = (NQSHItemRow*)calloc(cap, sizeof(NQSHItemRow));
    const char* p = kCatalogITEMS;
    while (p && *p) {
        const char* nl = strchr(p, '\n');
        size_t len = nl ? (size_t)(nl - p) : strlen(p);
        char* linebuf = dup_field(p, len);
        if (!linebuf) break;
        // 8 fields: id|name|cat|q|pt|line|attr|attrUp
        char* fields[8]; int nf = 0;
        char* cur = linebuf;
        while (nf < 8) { fields[nf++] = cur; char* sep = strchr(cur, '|'); if (!sep) break; *sep = 0; cur = sep + 1; }
        if (nf >= 6) {
            if (gItemRowCount >= cap) { cap *= 2; gItemRows = (NQSHItemRow*)realloc(gItemRows, cap * sizeof(NQSHItemRow)); }
            NQSHItemRow* r = &gItemRows[gItemRowCount++];
            memset(r, 0, sizeof(*r));
            r->id = atoi(fields[0]);
            r->name = strdup(fields[1] ? fields[1] : "");
            r->cat = (unsigned char)atoi(fields[2] ? fields[2] : "0");
            r->q = (unsigned char)atoi(fields[3] ? fields[3] : "0");
            r->pt = (unsigned char)atoi(fields[4] ? fields[4] : "0");
            r->line = (unsigned char)atoi(fields[5] ? fields[5] : "0");
            r->attr = strdup((nf > 6 && fields[6]) ? fields[6] : "");
            r->attrUp = strdup((nf > 7 && fields[7]) ? fields[7] : "");
        }
        free(linebuf);
        if (!nl) break;
        p = nl + 1;
    }
    LOG(@"catalog items loaded: %d (artifacts blob %zu bytes)", gItemRowCount, strlen(kCatalogARTIFACTS));
}

static const NQSHItemRow* catalog_item(int id) {
    load_catalog_blobs();
    for (int i = 0; i < gItemRowCount; i++) if (gItemRows[i].id == id) return &gItemRows[i];
    return NULL;
}

static Il2CppObject* gConfigManager = NULL;
static Il2CppObject* runtime_config_manager(void) {
    if (gConfigManager) return gConfigManager;
    Il2CppClass* cm = find_class("", "ConfigManager");
    if (!cm) return NULL;
    Il2CppMethod* m = il2cpp_class_get_method_from_name(cm, "get_Instance", 0);
    if (!m) return NULL;
    Il2CppObject* exc = NULL;
    gConfigManager = il2cpp_runtime_invoke(m, NULL, NULL, &exc);
    LOG(@"ConfigManager instance = %p", gConfigManager);
    return gConfigManager;
}

static Il2CppObject* runtime_equip_record(int id) {
    Il2CppObject* cm = runtime_config_manager();
    if (!cm) return NULL;
    Il2CppClass* cmk = il2cpp_object_get_class(cm);
    Il2CppField* f = il2cpp_class_get_field_from_name(cmk, "configEquipStat");
    if (!f) return NULL;
    Il2CppObject* table = il2cpp_field_get_value_object(f, cm);
    if (!table) return NULL;
    int32_t v = id; void* a[1] = { &v };
    Il2CppClass* tk = il2cpp_object_get_class(table);
    return call_method(table, tk, "GetConfigByID", 1, a, NULL);
}

static NSString* runtime_item_name(int id) {
    Il2CppObject* rec = runtime_equip_record(id);
    if (rec) {
        Il2CppClass* rk = il2cpp_object_get_class(rec);
        Il2CppField* nf = il2cpp_class_get_field_from_name(rk, "Name");
        if (nf) {
            Il2CppObject* ns = il2cpp_field_get_value_object(nf, rec);
            if (ns) { NSString* s = nsstr((Il2CppString*)ns); if (s && s.length) return s; }
        }
    }
    const NQSHItemRow* r = catalog_item(id);
    return r ? [NSString stringWithUTF8String:r->name] : nil;
}


// ---------------------------------------------------------------------------
// Menu UI: table sections -> chooser lists (search) -> number input sheets
// ---------------------------------------------------------------------------
@interface NQSHBlockHolder : NSObject
@property (nonatomic, copy) void (^block)(void);
@end
@implementation NQSHBlockHolder
@end

@interface NQSHChooser : NSObject <UITableViewDataSource, UITableViewDelegate, UISearchBarDelegate>
@property (nonatomic, retain) UIView* overlay;
@property (nonatomic, retain) UITableView* table;
@property (nonatomic, retain) NSArray* titles;
@property (nonatomic, retain) NSArray* subtitles;
@property (nonatomic, retain) NSArray* searchKeys;
@property (nonatomic, retain) NSMutableArray* filtered;
@property (nonatomic, retain) UISearchBar* search;
@property (nonatomic, assign) BOOL searchable;
@property (nonatomic, copy) void (^onPick)(NSInteger index);
@property (nonatomic, retain) NSArray* rarityKeys;
@property (nonatomic, retain) NSString* activeRarity;
@property (nonatomic, retain) UIScrollView* rarityBar;
@property (nonatomic, retain) NSMutableArray* rarityButtons;
+ (void)showInView:(UIView*)host title:(NSString*)title items:(NSArray*)items subtitles:(NSArray*)subs searchable:(BOOL)searchable onPick:(void (^)(NSInteger index))onPick;
+ (void)showInView:(UIView*)host title:(NSString*)title items:(NSArray*)items subtitles:(NSArray*)subs searchable:(BOOL)searchable rarityKeys:(NSArray*)rarityKeys onPick:(void (^)(NSInteger index))onPick;
@end

typedef struct { const char* name; const char* getter; int isLong; int kind; } NQSHCurrencyDef;

enum {
    SK_EXP = 100, SK_LEVEL = 101, SK_REBORN = 102, SK_SCORE = 103,
    SK_CHIPBOX_NORMAL = 104, SK_CHIPBOX_EPIC = 105, SK_PENDING_RANDOM_CHEST = 106
};

@interface NQSHMenuController : UIViewController <UITableViewDataSource, UITableViewDelegate, UITextFieldDelegate>
@property (nonatomic, retain) UITableView* table;
@property (nonatomic, retain) UILabel* status;
@property (nonatomic, retain) NSMutableArray* sections;
@property (nonatomic, retain) NSMutableArray* mailAcc;
- (void)buildSections;
- (void)chooseCurrency;
- (void)editCurrencyAtIndex:(NSInteger)idx;
- (void)chooseAllCurrencyInput;
- (void)chooseItem;
- (void)chooseItemTab:(NSInteger)tab;
- (void)chooseShopConfig;
- (void)chooseShopConfigCategory:(NSInteger)cat;
- (void)showShopConfigQty:(NSDictionary*)row;
- (void)promptManualShopConfig;
- (void)promptStageAll;
- (void)promptStageJump;
- (void)promptMailReward;
- (void)chooseMailReward;
- (void)chooseMailRewardCategory:(NSInteger)cat;
- (void)promptMailRewardTitle;
- (void)showItemInputSheet:(int)itemId name:(NSString*)name detail:(NSString*)detail;
- (void)showStatsSheetWithItemId:(int)itemId name:(NSString*)name subtitle:(NSString*)subtitle numLines:(int)numLines isGem:(BOOL)isGem;
- (void)promptManualItem;
- (void)chooseTitle;
- (void)chooseGrantsKind:(int)type;
- (void)showGrantInput:(int)type ident:(int)ident name:(NSString*)name detail:(NSString*)detail;
- (void)promptCard;
- (void)promptLevel;
- (void)saveAndUpload;
- (void)toast:(NSString*)msg;
- (void)showNumberSheet:(NSString*)title subtitle:(NSString*)subtitle initial:(NSString*)initial applyTitle:(NSString*)applyTitle onApply:(void (^)(NSString* text))onApply;
- (int64_t)readCurrency:(NQSHCurrencyDef)def save:(Il2CppObject*)save;
- (void)applyCurrency:(NQSHCurrencyDef)def target:(int64_t)target save:(Il2CppObject*)save;
- (void)onButtonTap:(id)sender;
- (void)closeMenu;
- (Il2CppObject*)findLatestEquip:(int)itemId isGem:(BOOL)isGem eqData:(Il2CppObject*)eqData;
- (void)applyEquipStats:(Il2CppObject*)one level:(int)level count:(int)count lineID:(int)lineID traitID:(int)traitID reforgeCount:(int)reforgeCount lineIds:(int*)lineIds rolls:(int*)rolls lineCount:(int)lineCount;
@end

@implementation NQSHChooser
+ (void)showInView:(UIView*)host title:(NSString*)title items:(NSArray*)items subtitles:(NSArray*)subs searchable:(BOOL)searchable onPick:(void (^)(NSInteger))onPick {
    [self showInView:host title:title items:items subtitles:subs searchable:searchable rarityKeys:nil onPick:onPick];
}
+ (void)showInView:(UIView*)host title:(NSString*)title items:(NSArray*)items subtitles:(NSArray*)subs searchable:(BOOL)searchable rarityKeys:(NSArray*)rarityKeys onPick:(void (^)(NSInteger))onPick {
    NQSHChooser* c = [[NQSHChooser alloc] init];
    c.titles = items; c.subtitles = subs; c.searchable = searchable; c.onPick = onPick; c.rarityKeys = rarityKeys;
    c.activeRarity = @"all";
    NSMutableArray* keys = [NSMutableArray arrayWithCapacity:items.count];
    for (NSUInteger i = 0; i < items.count; i++) {
        NSString* k = [NSString stringWithFormat:@"%@ %@", items[i], (subs && subs.count > i) ? subs[i] : @""];
        [keys addObject:[k lowercaseString]];
    }
    c.searchKeys = keys;
    c.filtered = [NSMutableArray arrayWithCapacity:items.count];
    for (NSUInteger i = 0; i < items.count; i++) [c.filtered addObject:@(i)];

    UIView* ov = [[UIView alloc] initWithFrame:host.bounds];
    ov.backgroundColor = [UIColor colorWithWhite:0 alpha:0.68];
    ov.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    CGFloat top = 60;
    UILabel* h = [[UILabel alloc] initWithFrame:CGRectMake(22, top, ov.bounds.size.width - 100, 34)];
    h.text = title; h.textColor = [UIColor colorWithRed:1.0 green:0.85 blue:0.2 alpha:1.0];
    h.font = [UIFont boldSystemFontOfSize:16]; h.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    [ov addSubview:h];
    UIButton* close = [UIButton buttonWithType:UIButtonTypeSystem];
    close.frame = CGRectMake(ov.bounds.size.width - 78, top, 70, 34);
    close.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin;
    [close setTitle:@"Đóng" forState:UIControlStateNormal];
    [close addTarget:c action:@selector(dismiss) forControlEvents:UIControlEventTouchUpInside];
    [ov addSubview:close];

    CGRect tframe = CGRectMake(12, top + 38, ov.bounds.size.width - 24, ov.bounds.size.height - top - 52);
    if (searchable) {
        UISearchBar* sb = [[UISearchBar alloc] initWithFrame:CGRectMake(12, top + 36, ov.bounds.size.width - 24, 42)];
        sb.delegate = c;
        sb.placeholder = @"Tìm theo tên hoặc ID...";
        sb.barStyle = UIBarStyleBlack;
        sb.searchBarStyle = UISearchBarStyleMinimal;
        sb.autoresizingMask = UIViewAutoresizingFlexibleWidth;
        sb.autocapitalizationType = UITextAutocapitalizationTypeNone;
        sb.autocorrectionType = UITextAutocorrectionTypeNo;
        c.search = sb;
        [ov addSubview:sb];
        tframe.origin.y += 44;
        tframe.size.height -= 44;
    }
    if (rarityKeys && rarityKeys.count) {
        UIScrollView* rb = [[UIScrollView alloc] initWithFrame:CGRectMake(12, tframe.origin.y, ov.bounds.size.width - 24, 34)];
        rb.showsHorizontalScrollIndicator = NO;
        rb.autoresizingMask = UIViewAutoresizingFlexibleWidth;
        c.rarityBar = rb;
        c.rarityButtons = [NSMutableArray array];
        NSArray* names = @[@"Tất cả", @"Thường", @"Tốt", @"Hiếm", @"Sử Thi", @"Huyền Thoại", @"Tối Thượng", @"Thần Thánh"];
        CGFloat x = 0;
        for (NSUInteger r = 0; r < names.count; r++) {
            UIButton* b = [UIButton buttonWithType:UIButtonTypeSystem];
            NSString* nm = names[r];
            CGFloat w = 62 + nm.length * 2.0;
            b.frame = CGRectMake(x, 2, w, 28);
            b.tag = (NSInteger)r;
            [b setTitle:nm forState:UIControlStateNormal];
            [b setTitleColor:(r == 0 ? [UIColor yellowColor] : [UIColor whiteColor]) forState:UIControlStateNormal];
            b.titleLabel.font = [UIFont systemFontOfSize:12];
            b.backgroundColor = (r == 0 ? [UIColor colorWithRed:0.25 green:0.5 blue:0.9 alpha:1] : [UIColor colorWithWhite:0.2 alpha:1]);
            b.layer.cornerRadius = 7;
            [b addTarget:c action:@selector(onRarityTap:) forControlEvents:UIControlEventTouchUpInside];
            [rb addSubview:b];
            [c.rarityButtons addObject:b];
            x += w + 5;
        }
        rb.contentSize = CGSizeMake(x, 34);
        [ov addSubview:rb];
        tframe.origin.y += 36;
        tframe.size.height -= 36;
    }
    UITableView* tv = [[UITableView alloc] initWithFrame:tframe style:UITableViewStylePlain];
    tv.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    tv.backgroundColor = [UIColor colorWithWhite:0.10 alpha:1];
    tv.layer.cornerRadius = 12;
    tv.layer.borderWidth = 1;
    tv.layer.borderColor = [UIColor colorWithRed:1.0 green:0.8 blue:0.2 alpha:0.7].CGColor;
    tv.dataSource = c; tv.delegate = c;
    tv.rowHeight = 56;
    c.overlay = ov; c.table = tv;
    [ov addSubview:tv];
    [host addSubview:ov];
    objc_setAssociatedObject(host, "nqsh_chooser", c, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (void)applyFilter {
    [self.filtered removeAllObjects];
    NSString* q = [[self.search.text ?: @"" stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]] lowercaseString];
    for (NSUInteger i = 0; i < self.titles.count; i++) {
        BOOL ok = (q.length == 0 || [self.searchKeys[i] rangeOfString:q].location != NSNotFound);
        if (ok && self.rarityKeys && self.rarityKeys.count > i && ![self.activeRarity isEqualToString:@"all"]) {
            ok = [self.rarityKeys[i] isEqualToString:self.activeRarity];
        }
        if (ok) [self.filtered addObject:@(i)];
    }
    [self.table reloadData];
}
- (void)onRarityTap:(UIButton*)sender {
    NSInteger r = sender.tag;
    self.activeRarity = (r <= 0) ? @"all" : [NSString stringWithFormat:@"%ld", (long)r];
    for (NSUInteger i = 0; i < self.rarityButtons.count; i++) {
        UIButton* b = self.rarityButtons[i];
        BOOL sel = ((NSInteger)i == r);
        [b setTitleColor:(sel ? [UIColor yellowColor] : [UIColor whiteColor]) forState:UIControlStateNormal];
        b.backgroundColor = sel ? [UIColor colorWithRed:0.25 green:0.5 blue:0.9 alpha:1] : [UIColor colorWithWhite:0.2 alpha:1];
    }
    [self applyFilter];
}
- (void)dismiss { [self.overlay removeFromSuperview]; }
- (void)searchBar:(UISearchBar*)sb textDidChange:(NSString*)text { [self applyFilter]; }
- (void)searchBarSearchButtonClicked:(UISearchBar*)sb { [sb resignFirstResponder]; }
- (NSInteger)tableView:(UITableView*)tv numberOfRowsInSection:(NSInteger)s { return (NSInteger)self.filtered.count; }
- (UITableViewCell*)tableView:(UITableView*)tv cellForRowAtIndexPath:(NSIndexPath*)ip {
    static NSString* cid = @"nqsh_choose_cell";
    UITableViewCell* cell = [tv dequeueReusableCellWithIdentifier:cid];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:cid];
        cell.backgroundColor = [UIColor colorWithWhite:0.12 alpha:1];
        cell.textLabel.textColor = [UIColor whiteColor];
        cell.textLabel.font = [UIFont systemFontOfSize:14];
        cell.detailTextLabel.textColor = [UIColor colorWithWhite:0.68 alpha:1];
        cell.detailTextLabel.font = [UIFont systemFontOfSize:11];
        cell.detailTextLabel.numberOfLines = 2;
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    }
    NSInteger idx = [self.filtered[ip.row] integerValue];
    cell.textLabel.text = (idx >= 0 && idx < (NSInteger)self.titles.count) ? self.titles[idx] : @"";
    cell.detailTextLabel.text = (self.subtitles && idx >= 0 && idx < (NSInteger)self.subtitles.count) ? self.subtitles[idx] : @"";
    return cell;
}
- (void)tableView:(UITableView*)tv didSelectRowAtIndexPath:(NSIndexPath*)ip {
    NSInteger idx = [self.filtered[ip.row] integerValue];
    void (^cb)(NSInteger) = self.onPick;
    [self dismiss];
    if (cb) cb(idx);
}
@end

static const NQSHCurrencyDef kCurrencies[] = {
    { "Bạc", "GetGold", 1, CK_GOLD_LONG },
    { "Vàng", "GetDiamond", 1, CK_DIAMOND_LONG },
    { "Lương Thảo", "GetKey", 0, CK_KEY_LONG },
    { "Bùa hồi sinh", "GetRebornCount", 0, SK_REBORN },
    { "Vé Tháp", "GetTowerTicket", 0, CK_TOWER_INT },
    { "Vé Vòng quay", "GetLuckyWheelTicket", 0, CK_LUCKY_INT },
    { "Vé Tranh Hùng", "GetPvPTicket", 0, CK_PVP_INT },
    { "Ngà Voi", "GetIvory", 1, CK_IVORY_LONG },
    { "Ấn Quang Vinh", "GetGlorySeal", 1, CK_GLORY_LONG },
    { "Khế Vàng", "GetJadeToken", 0, CK_JADE_INT },
    { "Cuốc", "GetIslandPickaxe", 0, CK_ISLAND_INT },
    { "Dưa Hấu", "GetWatermelon", 0, CK_WATERMELON_INT },
    { "Chuông Giáng Sinh", "GetXmasBell", 0, CK_XMASBELL_INT },
    { "Bông Tuyết", "GetXmasSnowflake", 0, CK_XMASSnow_INT },
    { "Vượt Ải Nhanh", "GetQuickBattleAttemps", 0, CK_QUICK_INT },
    { "Kinh nghiệm", "GetExp", 1, SK_EXP },
    { "Cấp tài khoản", "GetMainLevel", 0, SK_LEVEL },
    { "Điểm", "GetScore", 0, SK_SCORE },
    { "Chìa Bạc (Rương thường)", "GetChipBoxKey_Normal", 0, SK_CHIPBOX_NORMAL },
    { "Chìa Kim Cương (Rương epic)", "GetChipBoxKey_Epic", 0, SK_CHIPBOX_EPIC },
    { "Rương ngẫu nhiên đang chờ", "GetPendingRandomChest", 0, SK_PENDING_RANDOM_CHEST },
};
static const int kCurrencyCount = (int)(sizeof(kCurrencies)/sizeof(kCurrencies[0]));

static NSArray* catalog_lines(NSString* blob) {
    NSMutableArray* out = [NSMutableArray array];
    NSArray* lines = [blob componentsSeparatedByString:@"\n"];
    for (NSString* l in lines) if (l.length) [out addObject:[l componentsSeparatedByString:@"|"]];
    return out;
}

@implementation NQSHMenuController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor colorWithWhite:0.05 alpha:0.98];
    self.sections = [NSMutableArray array];
    UIView* header = [[UIView alloc] init];
    header.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:header];
    UILabel* title = [[UILabel alloc] init];
    title.text = @"NQSH TOOL";
    title.font = [UIFont boldSystemFontOfSize:19];
    title.textColor = [UIColor colorWithRed:1.0 green:0.82 blue:0.2 alpha:1.0];
    title.translatesAutoresizingMaskIntoConstraints = NO;
    [header addSubview:title];
    UIButton* closeBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    [closeBtn setTitle:@"✕" forState:UIControlStateNormal];
    closeBtn.titleLabel.font = [UIFont boldSystemFontOfSize:22];
    closeBtn.translatesAutoresizingMaskIntoConstraints = NO;
    [closeBtn addTarget:self action:@selector(closeMenu) forControlEvents:UIControlEventTouchUpInside];
    [header addSubview:closeBtn];
    [NSLayoutConstraint activateConstraints:@[
        [header.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor],
        [header.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [header.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [header.heightAnchor constraintEqualToConstant:42],
        [title.leadingAnchor constraintEqualToAnchor:header.leadingAnchor constant:14],
        [title.centerYAnchor constraintEqualToAnchor:header.centerYAnchor],
        [closeBtn.trailingAnchor constraintEqualToAnchor:header.trailingAnchor constant:-14],
        [closeBtn.centerYAnchor constraintEqualToAnchor:header.centerYAnchor],
    ]];
    self.status = [[UILabel alloc] init];
    self.status.text = @"Sẵn sàng";
    self.status.numberOfLines = 0;
    self.status.font = [UIFont systemFontOfSize:12];
    self.status.textColor = [UIColor colorWithRed:0.35 green:1.0 blue:0.45 alpha:1.0];
    self.status.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:self.status];
    self.table = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStyleGrouped];
    self.table.translatesAutoresizingMaskIntoConstraints = NO;
    self.table.backgroundColor = [UIColor clearColor];
    self.table.dataSource = self;
    self.table.delegate = self;
    self.table.separatorColor = [UIColor colorWithWhite:0.22 alpha:1];
    self.table.keyboardDismissMode = UIScrollViewKeyboardDismissModeOnDrag;
    [self.view addSubview:self.table];
    [NSLayoutConstraint activateConstraints:@[
        [self.status.topAnchor constraintEqualToAnchor:header.bottomAnchor constant:2],
        [self.status.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:14],
        [self.status.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-14],
        [self.table.topAnchor constraintEqualToAnchor:self.status.bottomAnchor constant:2],
        [self.table.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [self.table.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [self.table.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],
    ]];
    [self buildSections];
}
- (void)closeMenu { [[NSNotificationCenter defaultCenter] postNotificationName:@"NQSHMenuShouldHide" object:nil]; }
- (NSDictionary*)row:(NSString*)kind title:(NSString*)title detail:(NSString*)detail { return @{@"kind": kind, @"title": title, @"detail": detail ?: @""}; }
- (void)addSection:(NSString*)title rows:(NSArray*)rows { [self.sections addObject:@{@"title": title, @"rows": rows}]; }
- (void)buildSections {
    NSMutableArray* rows = [NSMutableArray array];
    [rows addObject:[self row:@"currency" title:@"Edit Current" detail:@"Chọn loại tiền tệ → nhập số tuyệt đối"]];
    [rows addObject:[self row:@"currency_all" title:@"Edit tất cả tiền tệ" detail:@"Nhập số cho từng loại trong 1 bảng"]];
    [self addSection:@"TIỀN TỆ" rows:rows];
    rows = [NSMutableArray array];
    [rows addObject:[self row:@"shop_config" title:@"Chỉnh Shop Config (RewardString)" detail:@"Chọn loại: tiền tệ / trang bị / linh vật / mảnh / bản vẽ / nguyên liệu (có rarity + stats)"]];
    [rows addObject:[self row:@"shop_config_manual" title:@"Nhập RewardString thủ công" detail:@"type,id,count → ghi vào ConfigTDShopSpecialPack ID 1"]];
    [rows addObject:[self row:@"shop_autoreset" title:[NSString stringWithFormat:@"Auto reset lượt mua: %@", gAutoResetBought ? @"BẬT" : @"TẮT"] detail:@"Luôn hiển thị/cho phép mua đủ Limit (GetLimitLeft hook)"]];
    [self addSection:@"SHOP CONFIG (Giá 1 Vàng, Limit 999)" rows:rows];
    rows = [NSMutableArray array];
    [rows addObject:[self row:@"stage_all" title:@"Qua ải nhanh - Hoàn thành tất cả" detail:@"TDChapterData.CheatCompleteAll()"]];
    [rows addObject:[self row:@"stage_jump" title:@"Nhảy tới chương..." detail:@"Nhập số chương → mở khoá + 100% win progress"]];
    [self addSection:@"ẢI / TIẾN ĐỘ" rows:rows];
    rows = [NSMutableArray array];
    [rows addObject:[self row:@"mail_reward" title:@"Tạo thư thưởng (chọn nhiều item)" detail:@"Chọn nhiều item + số lượng → tạo 1 thư có nhiều phần thưởng"]];
    [rows addObject:[self row:@"mail_reward_manual" title:@"Nhập RewardString thủ công" detail:@"type,id,count (nhiều mục cách nhau dấu ;)"]];
    [self addSection:@"HÒM THƯ" rows:rows];
    rows = [NSMutableArray array];
    [rows addObject:[self row:@"grant_title" title:@"Danh hiệu (Title)" detail:@"Chọn ID → nhập số lần"]];
    [rows addObject:[self row:@"grant_frame" title:@"Khung hồ sơ (Frame)" detail:@"Chọn ID → nhập số lần"]];
    [rows addObject:[self row:@"grant_avatar" title:@"Ảnh đại diện (Avatar)" detail:@"Chọn ID → nhập số lần"]];
    [rows addObject:[self row:@"grant_card" title:@"Thẻ (Card)" detail:@"Nhập ID → số lượng"]];
    [rows addObject:[self row:@"level" title:@"Main Level" detail:@"Nhập cấp tài khoản"]];
    [self addSection:@"GRANT" rows:rows];
    rows = [NSMutableArray array];
    [rows addObject:[self row:@"save" title:@"Lưu local + Upload server" detail:@"Touch meta + SetUserDataToServer"]];
    [self addSection:@"LƯU & SYNC" rows:rows];
}
- (NSInteger)numberOfSectionsInTableView:(UITableView*)tv { return (NSInteger)self.sections.count; }
- (NSInteger)tableView:(UITableView*)tv numberOfRowsInSection:(NSInteger)s { return (NSInteger)[self.sections[s][@"rows"] count]; }
- (NSString*)tableView:(UITableView*)tv titleForHeaderInSection:(NSInteger)s { return self.sections[s][@"title"]; }
- (CGFloat)tableView:(UITableView*)tv heightForRowAtIndexPath:(NSIndexPath*)ip { return 60; }
- (UITableViewCell*)tableView:(UITableView*)tv cellForRowAtIndexPath:(NSIndexPath*)ip {
    NSDictionary* r = self.sections[ip.section][@"rows"][ip.row];
    static NSString* cid = @"nqsh_main_cell";
    UITableViewCell* cell = [tv dequeueReusableCellWithIdentifier:cid];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:cid];
        cell.backgroundColor = [UIColor colorWithWhite:0.10 alpha:1];
        cell.textLabel.textColor = [UIColor colorWithRed:1.0 green:0.86 blue:0.35 alpha:1.0];
        cell.textLabel.font = [UIFont boldSystemFontOfSize:15];
        cell.detailTextLabel.textColor = [UIColor colorWithWhite:0.68 alpha:1];
        cell.detailTextLabel.font = [UIFont systemFontOfSize:11];
        cell.detailTextLabel.numberOfLines = 2;
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    }
    cell.textLabel.text = r[@"title"];
    cell.detailTextLabel.text = r[@"detail"];
    return cell;
}
- (void)tableView:(UITableView*)tv didSelectRowAtIndexPath:(NSIndexPath*)ip {
    [tv deselectRowAtIndexPath:ip animated:YES];
    NSDictionary* r = self.sections[ip.section][@"rows"][ip.row];
    NSString* kind = r[@"kind"];
    if ([kind isEqualToString:@"currency"]) [self chooseCurrency];
    else if ([kind isEqualToString:@"currency_all"]) [self chooseAllCurrencyInput];
    else if ([kind isEqualToString:@"shop_config"]) [self chooseShopConfig];
    else if ([kind isEqualToString:@"shop_config_manual"]) [self promptManualShopConfig];
    else if ([kind isEqualToString:@"shop_autoreset"]) { gAutoResetBought = !gAutoResetBought; [self buildSections]; [self.table reloadData]; [self toast:[NSString stringWithFormat:@"Auto reset lượt mua: %@", gAutoResetBought ? @"BẬT" : @"TẮT"]]; }
    else if ([kind isEqualToString:@"stage_all"]) [self promptStageAll];
    else if ([kind isEqualToString:@"stage_jump"]) [self promptStageJump];
    else if ([kind isEqualToString:@"mail_reward"]) [self chooseMailReward];
    else if ([kind isEqualToString:@"mail_reward_manual"]) [self promptMailReward];
    else if ([kind isEqualToString:@"grant_title"]) [self chooseTitle];
    else if ([kind isEqualToString:@"grant_frame"]) [self chooseGrantsKind:1];
    else if ([kind isEqualToString:@"grant_avatar"]) [self chooseGrantsKind:2];
    else if ([kind isEqualToString:@"grant_card"]) [self promptCard];
    else if ([kind isEqualToString:@"level"]) [self promptLevel];
    else if ([kind isEqualToString:@"save"]) [self saveAndUpload];
}

#pragma mark - Number input sheet

- (void)showNumberSheet:(NSString*)title subtitle:(NSString*)subtitle initial:(NSString*)initial applyTitle:(NSString*)applyTitle onApply:(void (^)(NSString* text))onApply {
    UIView* ov = [[UIView alloc] initWithFrame:self.view.bounds];
    ov.backgroundColor = [UIColor colorWithWhite:0 alpha:0.74];
    UIView* box = [[UIView alloc] initWithFrame:CGRectMake(16, 150, ov.bounds.size.width - 32, 210)];
    box.backgroundColor = [UIColor colorWithWhite:0.11 alpha:1];
    box.layer.cornerRadius = 16;
    box.layer.borderWidth = 1;
    box.layer.borderColor = [UIColor colorWithRed:1.0 green:0.8 blue:0.2 alpha:0.7].CGColor;
    box.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    [ov addSubview:box];
    UILabel* tl = [[UILabel alloc] initWithFrame:CGRectMake(16, 12, box.bounds.size.width - 32, 36)];
    tl.text = title; tl.numberOfLines = 2;
    tl.textColor = [UIColor colorWithRed:1.0 green:0.85 blue:0.2 alpha:1.0];
    tl.font = [UIFont boldSystemFontOfSize:15]; tl.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    [box addSubview:tl];
    UILabel* sub = [[UILabel alloc] initWithFrame:CGRectMake(16, 44, box.bounds.size.width - 32, 34)];
    sub.text = subtitle; sub.textColor = [UIColor colorWithWhite:0.7 alpha:1]; sub.font = [UIFont systemFontOfSize:11];
    sub.numberOfLines = 2;
    sub.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    [box addSubview:sub];
    UITextField* tf = [[UITextField alloc] initWithFrame:CGRectMake(16, 78, box.bounds.size.width - 32, 40)];
    tf.text = initial; tf.keyboardType = UIKeyboardTypeNumbersAndPunctuation;
    tf.autocorrectionType = UITextAutocorrectionTypeNo; tf.autocapitalizationType = UITextAutocapitalizationTypeNone;
    tf.backgroundColor = [UIColor colorWithWhite:0.18 alpha:1]; tf.textColor = [UIColor whiteColor];
    tf.font = [UIFont systemFontOfSize:18]; tf.borderStyle = UITextBorderStyleRoundedRect;
    tf.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    [box addSubview:tf];
    UIButton* apply = [UIButton buttonWithType:UIButtonTypeSystem];
    apply.frame = CGRectMake(16, 128, box.bounds.size.width - 32, 40);
    apply.backgroundColor = [UIColor colorWithRed:0.2 green:0.55 blue:0.95 alpha:1]; apply.layer.cornerRadius = 8;
    [apply setTitle:applyTitle forState:UIControlStateNormal]; [apply setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    apply.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    [box addSubview:apply];
    UIButton* close = [UIButton buttonWithType:UIButtonTypeSystem];
    close.frame = CGRectMake(16, 172, box.bounds.size.width - 32, 30);
    close.backgroundColor = [UIColor colorWithWhite:0.2 alpha:1]; close.layer.cornerRadius = 8;
    [close setTitle:@"Đóng" forState:UIControlStateNormal]; [close setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    close.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    [box addSubview:close];
    NQSHChooser* ch = [[NQSHChooser alloc] init]; ch.overlay = ov;
    [self.view addSubview:ov];
    objc_setAssociatedObject(self.view, "nqsh_input_ctx", ch, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    NQSHBlockHolder* applyH = [[NQSHBlockHolder alloc] init];
    applyH.block = ^{
        if (onApply) onApply(tf.text ?: @"");
        [ov removeFromSuperview];
    };
    objc_setAssociatedObject(apply, "nqsh_block", applyH, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [apply addTarget:self action:@selector(onButtonTap:) forControlEvents:UIControlEventTouchUpInside];
    NQSHBlockHolder* closeH = [[NQSHBlockHolder alloc] init];
    closeH.block = ^{ [ov removeFromSuperview]; };
    objc_setAssociatedObject(close, "nqsh_block", closeH, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [close addTarget:self action:@selector(onButtonTap:) forControlEvents:UIControlEventTouchUpInside];
}

#pragma mark - Currency

- (int64_t)readCurrency:(NQSHCurrencyDef)def save:(Il2CppObject*)save {
    if (!save) return 0;
    if (def.kind == SK_CHIPBOX_NORMAL) {
        int32_t t = 1; void* a[1] = { &t };
        Il2CppObject* r = call_method(save, gLocalSaveClass, "GetChipBoxKey", 1, a, NULL);
        return r ? *(int32_t*)il2cpp_object_unbox(r) : 0;
    }
    if (def.kind == SK_CHIPBOX_EPIC) {
        int32_t t = 2; void* a[1] = { &t };
        Il2CppObject* r = call_method(save, gLocalSaveClass, "GetChipBoxKey", 1, a, NULL);
        return r ? *(int32_t*)il2cpp_object_unbox(r) : 0;
    }
    return get_currency(save, [NSString stringWithUTF8String:def.getter], def.isLong ? YES : NO);
}
- (void)applyCurrency:(NQSHCurrencyDef)def target:(int64_t)target save:(Il2CppObject*)save {
    if (!save) return;
    int kind = def.kind;
    if (kind < 100) {
        set_currency_abs(save, (CurrencyKind)kind, target, [NSString stringWithUTF8String:def.name]);
        return;
    }
    switch (kind) {
        case SK_EXP: {
            int32_t t = (int32_t)(target > 2147483647LL ? 2147483647LL : target);
            void* a[1] = { &t }; call_method(save, gLocalSaveClass, "SetExp", 1, a, NULL); break;
        }
        case SK_LEVEL: {
            int32_t t = (int32_t)target; void* a[1] = { &t };
            call_method(save, gLocalSaveClass, "SetLevel", 1, a, NULL); break;
        }
        case SK_REBORN: {
            int32_t t = (int32_t)target; void* a[1] = { &t };
            call_method(save, gLocalSaveClass, "UserInfo_SetRebornCount", 1, a, NULL); break;
        }
        case SK_SCORE: {
            int32_t t = (int32_t)target; void* a[1] = { &t };
            call_method(save, gLocalSaveClass, "UserInfo_SetBestScore", 1, a, NULL); break;
        }
        case SK_CHIPBOX_NORMAL:
        case SK_CHIPBOX_EPIC: {
            int32_t type = (kind == SK_CHIPBOX_NORMAL) ? 1 : 2;
            int64_t cur = [self readCurrency:def save:save];
            int32_t delta = (int32_t)(target - cur);
            void* a[2] = { &type, &delta };
            call_method(save, gLocalSaveClass, "Modify_KeyChipBoxCount", 2, a, NULL); break;
        }
        case SK_PENDING_RANDOM_CHEST: {
            int32_t cur = (int32_t)[self readCurrency:def save:save];
            int32_t delta = (int32_t)(target - cur);
            void* a[1] = { &delta };
            call_method(save, gLocalSaveClass, "Modify_PendingRandomChest", 1, a, NULL); break;
        }
    }
}
- (void)chooseCurrency {
    ensure_game_classes();
    Il2CppObject* save = getsave();
    NSMutableArray* titles = [NSMutableArray array];
    NSMutableArray* subs = [NSMutableArray array];
    for (int i = 0; i < kCurrencyCount; i++) {
        [titles addObject:[NSString stringWithUTF8String:kCurrencies[i].name]];
        int64_t cur = [self readCurrency:kCurrencies[i] save:save];
        [subs addObject:[NSString stringWithFormat:@"Hiện tại: %lld", cur]];
    }
    [NQSHChooser showInView:self.view title:@"CHỌN TIỀN TỆ" items:titles subtitles:subs searchable:NO onPick:^(NSInteger idx) {
        [self editCurrencyAtIndex:idx];
    }];
}
- (void)editCurrencyAtIndex:(NSInteger)idx {
    if (idx < 0 || idx >= kCurrencyCount) return;
    ensure_game_classes();
    Il2CppObject* save = getsave();
    if (!save) { [self toast:@"Chưa có LocalSave.Instance"]; return; }
    NQSHCurrencyDef def = kCurrencies[idx];
    int64_t cur = [self readCurrency:def save:save];
    NSString* subtitle = [NSString stringWithFormat:@"Hiện tại: %lld", cur];
    [self showNumberSheet:[NSString stringWithUTF8String:def.name] subtitle:subtitle initial:[NSString stringWithFormat:@"%lld", cur] applyTitle:@"Áp dụng" onApply:^(NSString* text) {
        int64_t v = [text longLongValue]; if (v < 0) v = 0;
        ensure_game_classes();
        Il2CppObject* s2 = getsave(); if (!s2) return;
        [self applyCurrency:def target:v save:s2];
        [self toast:[NSString stringWithFormat:@"Đã set %@ = %lld", [NSString stringWithUTF8String:def.name], v]];
    }];
}
- (void)chooseAllCurrencyInput {
    ensure_game_classes();
    Il2CppObject* save = getsave();
    if (!save) { [self toast:@"Chưa có LocalSave.Instance"]; return; }
    UIView* ov = [[UIView alloc] initWithFrame:self.view.bounds];
    ov.backgroundColor = [UIColor colorWithWhite:0 alpha:0.80];
    CGFloat top = 50;
    UILabel* h = [[UILabel alloc] initWithFrame:CGRectMake(16, top, ov.bounds.size.width - 32, 34)];
    h.text = @"EDIT TẤT CẢ TIỀN TỆ"; h.textColor = [UIColor colorWithRed:1.0 green:0.85 blue:0.2 alpha:1.0];
    h.font = [UIFont boldSystemFontOfSize:17]; [ov addSubview:h];
    UIButton* close = [UIButton buttonWithType:UIButtonTypeSystem];
    close.frame = CGRectMake(ov.bounds.size.width - 80, top, 70, 32); [close setTitle:@"Đóng" forState:UIControlStateNormal]; [ov addSubview:close];
    UIScrollView* scroll = [[UIScrollView alloc] initWithFrame:CGRectMake(0, top + 38, ov.bounds.size.width, ov.bounds.size.height - top - 42)];
    scroll.keyboardDismissMode = UIScrollViewKeyboardDismissModeOnDrag; scroll.alwaysBounceVertical = YES; [ov addSubview:scroll];
    CGFloat y = 4;
    for (int i = 0; i < kCurrencyCount; i++) {
        NQSHCurrencyDef def = kCurrencies[i];
        UILabel* l = [[UILabel alloc] initWithFrame:CGRectMake(14, y, 190, 34)];
        l.text = [NSString stringWithUTF8String:def.name]; l.textColor = [UIColor whiteColor]; l.font = [UIFont systemFontOfSize:13]; [scroll addSubview:l];
        UITextField* tf = [[UITextField alloc] initWithFrame:CGRectMake(206, y, ov.bounds.size.width - 220, 34)];
        tf.text = [NSString stringWithFormat:@"%lld", [self readCurrency:def save:save]];
        tf.keyboardType = UIKeyboardTypeNumbersAndPunctuation; tf.autocorrectionType = UITextAutocorrectionTypeNo;
        tf.autocapitalizationType = UITextAutocapitalizationTypeNone;
        tf.backgroundColor = [UIColor colorWithWhite:0.16 alpha:1]; tf.textColor = [UIColor whiteColor];
        tf.font = [UIFont systemFontOfSize:14]; tf.borderStyle = UITextBorderStyleRoundedRect;
        tf.tag = 2000 + i; [scroll addSubview:tf]; y += 40;
    }
    UIButton* apply = [UIButton buttonWithType:UIButtonTypeSystem];
    apply.frame = CGRectMake(14, y + 6, ov.bounds.size.width - 28, 42);
    apply.backgroundColor = [UIColor colorWithRed:0.2 green:0.55 blue:0.95 alpha:1]; apply.layer.cornerRadius = 8;
    [apply setTitle:@"Áp dụng tất cả" forState:UIControlStateNormal]; [apply setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    [scroll addSubview:apply]; y += 58; scroll.contentSize = CGSizeMake(ov.bounds.size.width, y);
    NQSHChooser* ch = [[NQSHChooser alloc] init]; ch.overlay = ov;
    [self.view addSubview:ov];
    objc_setAssociatedObject(self.view, "nqsh_input_ctx", ch, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    NQSHBlockHolder* applyH = [[NQSHBlockHolder alloc] init];
    applyH.block = ^{
        ensure_game_classes();
        Il2CppObject* s2 = getsave(); if (!s2) return;
        for (int i = 0; i < kCurrencyCount; i++) {
            UITextField* tf = (UITextField*)[scroll viewWithTag:2000 + i];
            if (!tf) continue;
            NSString* txt = [tf.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
            if (txt.length == 0) continue;
            int64_t v = [txt longLongValue]; if (v < 0) v = 0;
            [self applyCurrency:kCurrencies[i] target:v save:s2];
        }
        [self toast:@"Đã áp dụng tất cả tiền tệ"];
    };
    objc_setAssociatedObject(apply, "nqsh_block", applyH, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [apply addTarget:self action:@selector(onButtonTap:) forControlEvents:UIControlEventTouchUpInside];
    NQSHBlockHolder* closeH = [[NQSHBlockHolder alloc] init];
    closeH.block = ^{ [ov removeFromSuperview]; };
    objc_setAssociatedObject(close, "nqsh_block", closeH, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [close addTarget:self action:@selector(onButtonTap:) forControlEvents:UIControlEventTouchUpInside];
}

#pragma mark - Items

- (void)chooseShopConfig {
    // Only Currency (1) & ConfigEquipStat (3) are valid in ConfigTDShopSpecialPack: TDShopSpecialPackItem.UpdateView
    // renders the reward via PropOneEquip and throws if RewardString uses avatar/frame/title/card props.
    NSArray* cats = @[@"Tất cả", @"Tiền tệ", @"Trang bị", @"Linh vật", @"Mảnh", @"Bản vẽ", @"Nguyên liệu"];
    NSArray* subs = @[@"478 ID hỗ trợ (tiền + item)", @"159 loại tiền (RewardType 1)", @"264 trang bị (RewardType 3)", @"42 linh vật/gem (RewardType 3)", @"Mảnh tướng + mảnh linh vật (RewardType 3)", @"6 bản vẽ (RewardType 3)", @"Tinh hoa, quặng, reroll (RewardType 3)"];
    [NQSHChooser showInView:self.view title:@"CHỌN LOẠI REWARD" items:cats subtitles:subs searchable:NO onPick:^(NSInteger idx) {
        [self chooseShopConfigCategory:idx];
    }];
}
- (void)chooseShopConfigCategory:(NSInteger)cat {
    load_buy_config();
    load_catalog_blobs();
    NSMutableArray* titles = [NSMutableArray array];
    NSMutableArray* subs = [NSMutableArray array];
    NSMutableArray* qkeys = [NSMutableArray array];
    NSMutableArray* rows = [NSMutableArray array];
    for (int i = 0; i < gBuyRowCount; i++) {
        NQSHBuyRow* r = &gBuyRows[i];
        BOOL ok = NO;
        NSString* c = [NSString stringWithUTF8String:r->cat ?: ""];
        switch (cat) {
            case 0: ok = (r->rtype == 1 || r->rtype == 3); break;
            case 1: ok = (r->rtype == 1); break;
            case 2: ok = (r->rtype == 3 && [c isEqualToString:@"Trang bị"]); break;
            case 3: ok = (r->rtype == 3 && [c isEqualToString:@"Linh vật"]); break;
            case 4: ok = (r->rtype == 3 && [c hasPrefix:@"Mảnh"]); break;
            case 5: ok = (r->rtype == 3 && [c isEqualToString:@"Bản vẽ"]); break;
            case 6: ok = (r->rtype == 3 && ([c isEqualToString:@"Tinh hoa"] || [c isEqualToString:@"Quặng"] || [c isEqualToString:@"Reroll"])); break;
            default: ok = (r->rtype == 1 || r->rtype == 3);
        }
        if (!ok) continue;
        [rows addObject:[NSValue valueWithPointer:r]];
        NSString* nm = r->name ? [NSString stringWithUTF8String:r->name] : @"?";
        NSString* ct = r->cat ? [NSString stringWithUTF8String:r->cat] : @"";
        NSString* ex = r->extra ? [NSString stringWithUTF8String:r->extra] : @"";
        [titles addObject:[NSString stringWithFormat:@"%d|%d — %@", r->rtype, r->rid, nm ?: @"?"]];
        NSUInteger q = 0;
        NSString* stats = @"";
        if (r->rtype == 3) {
            const NQSHItemRow* row = catalog_item(r->rid);
            if (row) {
                q = row->q;
                NSString* qname = (row->q && row->q < 9) ? [NSString stringWithUTF8String:gQualityNames[row->q]] : @"";
                NSString* attr = (row->attr && row->attr[0]) ? [NSString stringWithUTF8String:row->attr] : @"";
                NSString* attrUp = (row->attrUp && row->attrUp[0]) ? [NSString stringWithUTF8String:row->attrUp] : @"";
                NSString* catStr = [NSString stringWithUTF8String:gItemCatNames[row->cat <= 11 ? row->cat : 11]];
                NSMutableString* st = [NSMutableString stringWithString:@""];
                if (catStr.length) [st appendString:catStr];
                if (qname.length) [st appendFormat:@"%@%@", st.length ? @" • " : @"", qname];
                if (row->line > 0) [st appendFormat:@" • Line %d", row->line];
                if (attr.length) [st appendFormat:@" • %@", attr];
                if (attrUp.length && ![attrUp isEqualToString:@"0"]) [st appendFormat:@" (up: %@)", attrUp];
                stats = st;
            }
        }
        NSString* sub = [NSString stringWithFormat:@"%@ • %@%@", ct ?: @"", ex ?: @"", stats.length ? [NSString stringWithFormat:@" • %@", stats] : @""];
        [subs addObject:sub];
        [qkeys addObject:[NSString stringWithFormat:@"%lu", (unsigned long)q]];
    }
    [NQSHChooser showInView:self.view title:[NSString stringWithFormat:@"SHOP CONFIG (%d)", (int)rows.count] items:titles subtitles:subs searchable:YES rarityKeys:qkeys onPick:^(NSInteger idx) {
        if (idx < 0 || idx >= (NSInteger)rows.count) return;
        NQSHBuyRow* r = (NQSHBuyRow*)[rows[idx] pointerValue];
        NSString* nm = r->name ? [NSString stringWithUTF8String:r->name] : @"?";
        NSString* ct = r->cat ? [NSString stringWithUTF8String:r->cat] : @"";
        NSString* stats = (idx < (NSInteger)subs.count) ? subs[idx] : @"";
        [self showShopConfigQty:@{@"type": @(r->rtype), @"id": @(r->rid), @"name": nm ?: @"?", @"detail": [NSString stringWithFormat:@"%@ (%@)", stats ?: @"", ct ?: @""]}];
    }];
}
- (void)showShopConfigQty:(NSDictionary*)row {
    int rtype = [row[@"type"] intValue], rid = [row[@"id"] intValue];
    NSString* name = row[@"name"] ?: @"";
    NSString* title = [NSString stringWithFormat:@"%d|%d — %@", rtype, rid, name];
    NSString* det = row[@"detail"] ?: @"";
    NSString* sub = [NSString stringWithFormat:@"%@\nNhập số lượng (PurchaseType=3, Limit=999, Price=1)", det];
    [self showNumberSheet:title subtitle:sub initial:@"1" applyTitle:@"Ghi vào Shop Config" onApply:^(NSString* text) {
        int cnt = [text intValue]; if (cnt <= 0) cnt = 1;
        BOOL ok = patch_shop_config(rtype, rid, cnt);
        [self toast:[NSString stringWithFormat:@"%@ RewardString %d,%d,%d", ok ? @"Đã ghi" : @"LỖI ghi", rtype, rid, cnt]];
        if (!ok) nqsh_copy_debug_to_clipboard(@"patch_shop_config failed"); else nqsh_copy_debug_to_clipboard(@"patch_shop_config OK");
    }];
}
- (void)promptManualShopConfig {
    UIAlertController* ac = [UIAlertController alertControllerWithTitle:@"Nhập RewardString" message:@"format: type,id,count (vd 1,2,100 hoặc 3,30201,5)" preferredStyle:UIAlertControllerStyleAlert];
    [ac addTextFieldWithConfigurationHandler:^(UITextField* tf) { tf.placeholder = @"type,id,count"; tf.keyboardType = UIKeyboardTypeNumbersAndPunctuation; }];
    [ac addAction:[UIAlertAction actionWithTitle:@"Huỷ" style:UIAlertActionStyleCancel handler:nil]];
    [ac addAction:[UIAlertAction actionWithTitle:@"Ghi" style:UIAlertActionStyleDefault handler:^(UIAlertAction* a) {
        NSArray* parts = [ac.textFields[0].text componentsSeparatedByString:@","];
        if (parts.count < 3) { [self toast:@"Sai format"]; return; }
        int rt = [parts[0] intValue], ri = [parts[1] intValue], cc = [parts[2] intValue];
        if (rt <= 0 || ri <= 0 || cc <= 0) { [self toast:@"Giá trị không hợp lệ"]; return; }
        BOOL ok = patch_shop_config(rt, ri, cc);
        [self toast:[NSString stringWithFormat:@"%@ RewardString %d,%d,%d", ok ? @"Đã ghi" : @"LỖI ghi", rt, ri, cc]];
        nqsh_copy_debug_to_clipboard(ok ? @"patch_shop_config OK" : @"patch_shop_config failed");
    }]];
    [self presentViewController:ac animated:YES completion:nil];
}

- (void)promptStageAll {
    UIAlertController* ac = [UIAlertController alertControllerWithTitle:@"Qua ải nhanh" message:@"Hoàn thành tất cả ải & chương (CheatCompleteAll)?" preferredStyle:UIAlertControllerStyleAlert];
    [ac addAction:[UIAlertAction actionWithTitle:@"Huỷ" style:UIAlertActionStyleCancel handler:nil]];
    [ac addAction:[UIAlertAction actionWithTitle:@"Thực hiện" style:UIAlertActionStyleDefault handler:^(UIAlertAction* a) {
        BOOL ok = cheat_complete_all_stages();
        [self toast:ok ? @"Đã hoàn thành tất cả ải" : @"LỖI hoàn thành ải"];
        nqsh_copy_debug_to_clipboard(ok ? @"CheatCompleteAll OK" : @"CheatCompleteAll FAILED");
    }]];
    [self presentViewController:ac animated:YES completion:nil];
}
- (void)promptStageJump {
    UIAlertController* ac = [UIAlertController alertControllerWithTitle:@"Nhảy tới chương" message:@"Nhập số chương muốn mở khoá (VD 10)" preferredStyle:UIAlertControllerStyleAlert];
    [ac addTextFieldWithConfigurationHandler:^(UITextField* tf) { tf.placeholder = @"Chapter"; tf.keyboardType = UIKeyboardTypeNumberPad; }];
    [ac addAction:[UIAlertAction actionWithTitle:@"Huỷ" style:UIAlertActionStyleCancel handler:nil]];
    [ac addAction:[UIAlertAction actionWithTitle:@"Nhảy" style:UIAlertActionStyleDefault handler:^(UIAlertAction* a) {
        int ch = [ac.textFields[0].text intValue];
        if (ch <= 0) return;
        BOOL ok = jump_to_chapter(ch);
        [self toast:[NSString stringWithFormat:@"%@ nhảy tới chương %d", ok ? @"Đã" : @"LỖI", ch]];
        nqsh_copy_debug_to_clipboard(ok ? @"jump_to_chapter OK" : @"jump_to_chapter FAILED");
    }]];
    [self presentViewController:ac animated:YES completion:nil];
}
- (void)chooseMailReward {
    if (!self.mailAcc) self.mailAcc = [NSMutableArray array];
    NSInteger n = (NSInteger)self.mailAcc.count;
    NSArray* cats = @[
        [NSString stringWithFormat:@"XONG — Tạo thư (%ld mục)", (long)n],
        @"Xoá danh sách đã chọn",
        @"Tất cả", @"Tiền tệ", @"Trang bị", @"Linh vật", @"Mảnh", @"Bản vẽ", @"Nguyên liệu"
    ];
    NSArray* subs = @[@"Tạo mail với các phần thưởng đã chọn", @"Bắt đầu lại", @"478 ID hỗ trợ", @"159 loại tiền", @"264 trang bị", @"42 linh vật/gem", @"Mảnh tướng + mảnh linh vật", @"6 bản vẽ", @"Tinh hoa, quặng, reroll"];
    [NQSHChooser showInView:self.view title:@"THƯ THƯỞNG — CHỌN PHẦN THƯỞNG" items:cats subtitles:subs searchable:NO onPick:^(NSInteger idx) {
        if (idx == 0) { [self promptMailRewardTitle]; return; }
        if (idx == 1) { [self.mailAcc removeAllObjects]; [self toast:@"Đã xoá danh sách"]; [self chooseMailReward]; return; }
        [self chooseMailRewardCategory:idx - 2];
    }];
}
- (void)chooseMailRewardCategory:(NSInteger)cat {
    load_buy_config();
    load_catalog_blobs();
    NSMutableArray* titles = [NSMutableArray array];
    NSMutableArray* subs = [NSMutableArray array];
    NSMutableArray* qkeys = [NSMutableArray array];
    NSMutableArray* rows = [NSMutableArray array];
    for (int i = 0; i < gBuyRowCount; i++) {
        NQSHBuyRow* r = &gBuyRows[i];
        BOOL ok = NO;
        NSString* c = [NSString stringWithUTF8String:r->cat ?: ""];
        switch (cat) {
            case 0: ok = (r->rtype == 1 || r->rtype == 3); break;
            case 1: ok = (r->rtype == 1); break;
            case 2: ok = (r->rtype == 3 && [c isEqualToString:@"Trang bị"]); break;
            case 3: ok = (r->rtype == 3 && [c isEqualToString:@"Linh vật"]); break;
            case 4: ok = (r->rtype == 3 && [c hasPrefix:@"Mảnh"]); break;
            case 5: ok = (r->rtype == 3 && [c isEqualToString:@"Bản vẽ"]); break;
            case 6: ok = (r->rtype == 3 && ([c isEqualToString:@"Tinh hoa"] || [c isEqualToString:@"Quặng"] || [c isEqualToString:@"Reroll"])); break;
            default: ok = (r->rtype == 1 || r->rtype == 3);
        }
        if (!ok) continue;
        [rows addObject:[NSValue valueWithPointer:r]];
        NSString* nm = r->name ? [NSString stringWithUTF8String:r->name] : @"?";
        NSString* ct = r->cat ? [NSString stringWithUTF8String:r->cat] : @"";
        NSString* ex = r->extra ? [NSString stringWithUTF8String:r->extra] : @"";
        [titles addObject:[NSString stringWithFormat:@"%d|%d — %@", r->rtype, r->rid, nm ?: @"?"]];
        NSUInteger q = 0;
        NSString* stats = @"";
        if (r->rtype == 3) {
            const NQSHItemRow* row = catalog_item(r->rid);
            if (row) {
                q = row->q;
                NSString* qname = (row->q && row->q < 9) ? [NSString stringWithUTF8String:gQualityNames[row->q]] : @"";
                NSString* attr = (row->attr && row->attr[0]) ? [NSString stringWithUTF8String:row->attr] : @"";
                NSString* catStr = [NSString stringWithUTF8String:gItemCatNames[row->cat <= 11 ? row->cat : 11]];
                NSMutableString* st = [NSMutableString stringWithString:@""];
                if (catStr.length) [st appendString:catStr];
                if (qname.length) [st appendFormat:@"%@%@", st.length ? @" • " : @"", qname];
                if (row->line > 0) [st appendFormat:@" • Line %d", row->line];
                if (attr.length) [st appendFormat:@" • %@", attr];
                stats = st;
            }
        }
        [subs addObject:[NSString stringWithFormat:@"%@ • %@%@", ct ?: @"", ex ?: @"", stats.length ? [NSString stringWithFormat:@" • %@", stats] : @""]];
        [qkeys addObject:[NSString stringWithFormat:@"%lu", (unsigned long)q]];
    }
    NSInteger already = (NSInteger)self.mailAcc.count;
    [NQSHChooser showInView:self.view title:[NSString stringWithFormat:@"CHỌN PHẦN THƯỞNG (%d) • đã chọn %ld", (int)rows.count, (long)already] items:titles subtitles:subs searchable:YES rarityKeys:qkeys onPick:^(NSInteger idx) {
        if (idx < 0 || idx >= (NSInteger)rows.count) return;
        NQSHBuyRow* r = (NQSHBuyRow*)[rows[idx] pointerValue];
        NSString* nm = r->name ? [NSString stringWithUTF8String:r->name] : @"?";
        int rtype = r->rtype, rid = r->rid;
        [self showNumberSheet:[NSString stringWithFormat:@"%d|%d — %@", rtype, rid, nm] subtitle:@"Nhập số lượng cho phần thưởng này" initial:@"1" applyTitle:@"Thêm vào thư" onApply:^(NSString* text) {
            int cnt = [text intValue]; if (cnt <= 0) cnt = 1;
            if (!self.mailAcc) self.mailAcc = [NSMutableArray array];
            NSString* tok = [NSString stringWithFormat:@"%d,%d,%d", rtype, rid, cnt];
            [self.mailAcc addObject:tok];
            [self toast:[NSString stringWithFormat:@"Đã thêm %@ (%ld mục)", tok, (long)self.mailAcc.count]];
            [self chooseMailReward];
        }];
    }];
}
- (void)promptMailRewardTitle {
    if (!self.mailAcc || self.mailAcc.count == 0) { [self toast:@"Chưa chọn phần thưởng nào"]; return; }
    NSString* joined = [self.mailAcc componentsJoinedByString:@";"];
    UIAlertController* ac = [UIAlertController alertControllerWithTitle:@"Tạo thư thưởng" message:[NSString stringWithFormat:@"%ld phần thưởng: %@", (long)self.mailAcc.count, joined] preferredStyle:UIAlertControllerStyleAlert];
    [ac addTextFieldWithConfigurationHandler:^(UITextField* tf) { tf.placeholder = @"Tiêu đề thư"; tf.text = @"Phần thưởng NQSH"; }];
    [ac addAction:[UIAlertAction actionWithTitle:@"Huỷ" style:UIAlertActionStyleCancel handler:nil]];
    [ac addAction:[UIAlertAction actionWithTitle:@"Gửi thư" style:UIAlertActionStyleDefault handler:^(UIAlertAction* a) {
        NSString* title = ac.textFields[0].text.length ? ac.textFields[0].text : @"Phần thưởng NQSH";
        BOOL ok = add_reward_mail(title, @"Phần thưởng từ NQSH Menu", joined);
        [self toast:ok ? @"Đã tạo thư thưởng" : @"LỖI tạo thư"];
        nqsh_copy_debug_to_clipboard(ok ? [NSString stringWithFormat:@"add_reward_mail OK: %@", joined] : @"add_reward_mail FAILED");
        if (ok) [self.mailAcc removeAllObjects];
    }]];
    [self presentViewController:ac animated:YES completion:nil];
}
- (void)promptMailReward {
    UIAlertController* ac = [UIAlertController alertControllerWithTitle:@"Thư thưởng" message:@"format RewardString: type,id,count (vd 1,2,100 hoặc 3,30201,5)" preferredStyle:UIAlertControllerStyleAlert];
    [ac addTextFieldWithConfigurationHandler:^(UITextField* tf) { tf.placeholder = @"RewardString"; tf.keyboardType = UIKeyboardTypeNumbersAndPunctuation; }];
    [ac addTextFieldWithConfigurationHandler:^(UITextField* tf) { tf.placeholder = @"Tiêu đề (tuỳ chọn)"; }];
    [ac addAction:[UIAlertAction actionWithTitle:@"Huỷ" style:UIAlertActionStyleCancel handler:nil]];
    [ac addAction:[UIAlertAction actionWithTitle:@"Tạo thư" style:UIAlertActionStyleDefault handler:^(UIAlertAction* a) {
        NSString* rs = [ac.textFields[0].text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
        if (rs.length == 0) { [self toast:@"Thiếu RewardString"]; return; }
        NSString* title = ac.textFields[1].text.length ? ac.textFields[1].text : @"Phần thưởng NQSH";
        BOOL ok = add_reward_mail(title, @"Phần thưởng từ NQSH Menu", rs);
        [self toast:ok ? @"Đã tạo thư thưởng" : @"LỖI tạo thư"];
        nqsh_copy_debug_to_clipboard(ok ? @"add_reward_mail OK" : @"add_reward_mail FAILED");
    }]];
    [self presentViewController:ac animated:YES completion:nil];
}

- (void)chooseItem {
    // Only ITEM tab now (no equip/gem tabs)
    [self chooseItemTab:2];
}
- (void)chooseItemTab:(NSInteger)tab {
    load_catalog_blobs();
    NSMutableArray* titles = [NSMutableArray array];
    NSMutableArray* subs = [NSMutableArray array];
    NSMutableArray* qkeys = [NSMutableArray array];
    NSMutableArray* ids = [NSMutableArray array];
    for (int i = 0; i < gItemRowCount; i++) {
        NQSHItemRow* r = &gItemRows[i];
        BOOL inTab = (tab == 0) ? (r->pt == 0) : (tab == 1) ? (r->pt == 11) : (r->pt != 0 && r->pt != 11);
        if (!inTab) continue;
        [ids addObject:@(r->id)];
        NSString* nm = [NSString stringWithUTF8String:r->name ?: ""] ?: @"";
        [titles addObject:[NSString stringWithFormat:@"%d — %@", r->id, nm]];
        const char* qa = (r->q && r->q < 9) ? gQualityNames[r->q] : "";
        NSString* attr = (r->attr && r->attr[0]) ? [NSString stringWithUTF8String:r->attr] : @"";
        NSString* attrUp = (r->attrUp && r->attrUp[0] && strcmp(r->attrUp, "0") != 0) ? [NSString stringWithUTF8String:r->attrUp] : @"";
        NSString* catStr = [NSString stringWithUTF8String:gItemCatNames[r->cat <= 11 ? r->cat : 11]];
        NSString* qStr = qa[0] ? [NSString stringWithUTF8String:qa] : @"";
        NSString* sub = [NSString stringWithFormat:@"%@%@%@%@%@%@%@", catStr, qStr.length ? @" • " : @"", qStr,
                         r->line > 0 ? [NSString stringWithFormat:@" • Line %d", r->line] : @"",
                         attr.length ? [NSString stringWithFormat:@" • %@", attr] : @"",
                         attrUp.length ? [NSString stringWithFormat:@" (up: %@)", attrUp] : @"", @""];
        [subs addObject:sub];
        [qkeys addObject:[NSString stringWithFormat:@"%d", r->q]];
    }
    NSString* title = [NSString stringWithFormat:@"%@ (%d)", (tab == 0 ? @"EQUIP" : tab == 1 ? @"LINH VẬT" : @"ITEM"), (int)titles.count];
    [NQSHChooser showInView:self.view title:title items:titles subtitles:subs searchable:YES rarityKeys:qkeys onPick:^(NSInteger idx) {
        if (idx < 0 || idx >= (NSInteger)ids.count) return;
        int itemId = [ids[idx] intValue];
        NSString* nm = titles[idx];
        NSString* detail = (idx < (NSInteger)subs.count) ? subs[idx] : @"";
        [self showItemInputSheet:itemId name:nm detail:detail];
    }];
}
- (void)showItemInputSheet:(int)itemId name:(NSString*)name detail:(NSString*)detail {
    const NQSHItemRow* row = catalog_item(itemId);
    BOOL editable = row && (row->pt == 0 || row->pt == 11);
    [self showNumberSheet:name subtitle:detail initial:@"1" applyTitle:@"Mua (1 Vàng)" onApply:^(NSString* text) {
        int cnt = [text intValue]; if (cnt <= 0) cnt = 1;
        BOOL ok = add_item(itemId, cnt);
        [self toast:[NSString stringWithFormat:@"%@ %@ x%d (giá 1 Vàng)", ok ? @"Đã mua" : @"LỖI mua", name, cnt]];
        if (!ok) nqsh_copy_debug_to_clipboard(@"add_item FAILED");
        (void)editable;
    }];
}
- (void)promptManualItem {
    UIAlertController* ac = [UIAlertController alertControllerWithTitle:@"Thêm item theo ID" message:@"Nhập ID (ConfigEquipStat)" preferredStyle:UIAlertControllerStyleAlert];
    [ac addTextFieldWithConfigurationHandler:^(UITextField* tf) { tf.placeholder = @"ID"; tf.keyboardType = UIKeyboardTypeNumberPad; }];
    [ac addTextFieldWithConfigurationHandler:^(UITextField* tf) { tf.placeholder = @"Số lượng"; tf.text = @"1"; tf.keyboardType = UIKeyboardTypeNumberPad; }];
    [ac addAction:[UIAlertAction actionWithTitle:@"Huỷ" style:UIAlertActionStyleCancel handler:nil]];
    [ac addAction:[UIAlertAction actionWithTitle:@"Thêm" style:UIAlertActionStyleDefault handler:^(UIAlertAction* a) {
        int iid = [ac.textFields[0].text intValue];
        int cnt = [ac.textFields[1].text intValue]; if (cnt <= 0) cnt = 1;
        if (iid <= 0) return;
        BOOL ok2 = add_item(iid, cnt);
        NSString* nm = runtime_item_name(iid);
        [self toast:[NSString stringWithFormat:@"%@ %d x%d (%@) giá 1 Vàng", ok2 ? @"Đã mua" : @"LỖI mua", iid, cnt, nm ?: @"?"]];
        if (!ok2) nqsh_copy_debug_to_clipboard(@"add_item FAILED");
    }]];
    [self presentViewController:ac animated:YES completion:nil];
}

#pragma mark - Stats editor (all editable lines + max info)

// ObscuredInt raw layout (CodeStage): key i32 @0, hidden i32 @4, fake i32 @8, fakeActive bool @12, inited bool @13, size 16.
static int32_t readObInt(uint8_t* p) {
    int32_t key = *(int32_t*)(p);
    int32_t hidden = *(int32_t*)(p + 4);
    uint8_t inited = *(uint8_t*)(p + 13);
    return inited ? (hidden ^ key) : *(int32_t*)(p + 8);
}
static void writeObInt(uint8_t* p, int32_t value) {
    *(int32_t*)(p) = 0;            // key
    *(int32_t*)(p + 4) = value;    // hidden
    *(int32_t*)(p + 8) = value;    // fake
    *(uint8_t*)(p + 12) = 0;       // fakeActive
    *(uint8_t*)(p + 13) = 1;       // inited
}
static int32_t gearArrLen(void* arr) { return arr ? *(int32_t*)((uint8_t*)arr + 0x18) : 0; }
static uint8_t* gearArrData(void* arr) { return arr ? (uint8_t*)arr + 0x20 : NULL; }

- (Il2CppObject*)findLatestEquip:(int)itemId isGem:(BOOL)isGem eqData:(Il2CppObject*)eqData {
    if (!eqData) return NULL;
    Il2CppClass* eqClass = il2cpp_object_get_class(eqData);
    const char* listMethod = isGem ? "GetHaveChips" : "GetHaveEquips";
    uint8_t noWear = 0, includeLocked = 1;
    void* la[2] = { &noWear, &includeLocked };
    Il2CppObject* list = call_method(eqData, eqClass, listMethod, 2, la, NULL);
    if (!list) return NULL;
    void* itemsArr = *(void**)((uint8_t*)list + 0x10);
    int32_t size = *(int32_t*)((uint8_t*)list + 0x18);
    if (!itemsArr || size <= 0) return NULL;
    void* vec = *(void**)((uint8_t*)itemsArr + 0x20);
    Il2CppObject* best = NULL; uint64_t bestRow = 0;
    for (int32_t i = 0; i < size; i++) {
        Il2CppObject* o = *(Il2CppObject**)((uint8_t*)vec + i * 8);
        if (!o) continue;
        int32_t eid = 0; Il2CppField* f = il2cpp_class_get_field_from_name(il2cpp_object_get_class(o), "EquipID");
        if (f && il2cpp_field_get_value) { il2cpp_field_get_value(o, f, &eid); if (eid == itemId) {
            uint64_t row = *(uint64_t*)((uint8_t*)o + 0x10);
            if (!best || row > bestRow) { best = o; bestRow = row; }
        } }
    }
    return best;
}

- (void)applyEquipStats:(Il2CppObject*)one
                   level:(int)level
                   count:(int)count
                 lineID:(int)lineID
              traitID:(int)traitID
         reforgeCount:(int)reforgeCount
               lineIds:(int*)lineIds
                 rolls:(int*)rolls
              lineCount:(int)lineCount {
    if (!one) return;
    uint8_t* raw = (uint8_t*)one;
    *(int32_t*)(raw + 0x1C) = level;                       // Level int
    writeObInt(raw + 0x20, count);                          // Count ObscuredInt
    writeObInt(raw + 0x38, lineID);                         // LineID (chip)
    writeObInt(raw + 0x60, reforgeCount);                   // ReforgeCount
    writeObInt(raw + 0xB0, traitID);                        // TraitID
    if (lineCount > 0 && lineIds && rolls) {
        void* idsArr = *(void**)(raw + 0x48);
        void* rollsArr = *(void**)(raw + 0x50);
        int32_t n = gearArrLen(idsArr);
        if (n > 0) {
            uint8_t* idData = gearArrData(idsArr);
            uint8_t* rollData = gearArrData(rollsArr);
            for (int i = 0; i < n; i++) {
                int v = (i < lineCount) ? lineIds[i] : 0;
                int r = (i < lineCount) ? rolls[i] : 0;
                writeObInt(idData + i * 16, v);
                writeObInt(rollData + i * 16, r);
            }
        }
    }
    ERRLOG(@"applyEquipStats done lvl=%d cnt=%d line=%d trait=%d reforge=%d lines=%d", level, count, lineID, traitID, reforgeCount, lineCount);
}


- (void)showStatsSheetWithItemId:(int)itemId name:(NSString*)name subtitle:(NSString*)subtitle numLines:(int)numLines isGem:(BOOL)isGem {
    (void)numLines;
    ensure_game_classes();
    Il2CppObject* save = getsave();
    Il2CppObject* eqData = save ? call_method(save, gLocalSaveClass, "GetEquips", 0, NULL, NULL) : NULL;
    Il2CppObject* one = [self findLatestEquip:itemId isGem:isGem eqData:eqData];
    if (!one) { ERRLOG(@"stats sheet: EquipOne not found for %d", itemId); nqsh_copy_debug_to_clipboard(@"stats sheet: EquipOne not found"); return; }
    uint8_t* raw = (uint8_t*)one;

    // Read current values
    int32_t curLevel = *(int32_t*)(raw + 0x1C);
    int32_t curCount = readObInt(raw + 0x20);
    int32_t curLine = readObInt(raw + 0x38);
    int32_t curReforge = readObInt(raw + 0x60);
    int32_t curTrait = readObInt(raw + 0xB0);
    void* idsArr = *(void**)(raw + 0x48);
    void* rollsArr = *(void**)(raw + 0x50);
    int nLines = gearArrLen(idsArr);

    NSString* sub2 = [NSString stringWithFormat:@"%@\nLevel/Line/Trait/Reforge hiện tại hiển thị sẵn", subtitle ?: @""];

    UIView* ov = [[UIView alloc] initWithFrame:self.view.bounds];
    ov.backgroundColor = [UIColor colorWithWhite:0 alpha:0.80];
    UIScrollView* scroll = [[UIScrollView alloc] initWithFrame:CGRectMake(0, 50, ov.bounds.size.width, ov.bounds.size.height - 70)];
    scroll.keyboardDismissMode = UIScrollViewKeyboardDismissModeOnDrag;
    scroll.alwaysBounceVertical = YES;
    [ov addSubview:scroll];
    UILabel* h = [[UILabel alloc] initWithFrame:CGRectMake(14, 6, ov.bounds.size.width - 90, 24)];
    h.text = [NSString stringWithFormat:@"SỬA STATS — %@", name];
    h.textColor = [UIColor colorWithRed:1.0 green:0.85 blue:0.2 alpha:1.0];
    h.font = [UIFont boldSystemFontOfSize:14];
    [scroll addSubview:h];
    UIButton* close = [UIButton buttonWithType:UIButtonTypeSystem];
    close.frame = CGRectMake(ov.bounds.size.width - 74, 2, 66, 30);
    [close setTitle:@"Đóng" forState:UIControlStateNormal];
    [scroll addSubview:close];
    UILabel* subL = [[UILabel alloc] initWithFrame:CGRectMake(14, 30, ov.bounds.size.width - 28, 30)];
    subL.text = sub2; subL.numberOfLines = 2; subL.textColor = [UIColor colorWithWhite:0.7 alpha:1]; subL.font = [UIFont systemFontOfSize:11];
    [scroll addSubview:subL];

    __block CGFloat y = 66;
    NSMutableArray* fields = [NSMutableArray array];
    NSMutableArray* labels = [NSMutableArray array];

    void (^addRow)(NSString*, NSString*, int, int) = ^void(NSString* label, NSString* val, int tagBase, int maxV) {
        UILabel* l = [[UILabel alloc] initWithFrame:CGRectMake(12, y + 4, 150, 28)];
        l.text = label; l.textColor = [UIColor whiteColor]; l.font = [UIFont systemFontOfSize:12];
        [scroll addSubview:l];
        UITextField* tf = [[UITextField alloc] initWithFrame:CGRectMake(168, y, ov.bounds.size.width - 182, 30)];
        tf.text = val; tf.keyboardType = UIKeyboardTypeNumbersAndPunctuation;
        tf.autocorrectionType = UITextAutocorrectionTypeNo; tf.autocapitalizationType = UITextAutocapitalizationTypeNone;
        tf.backgroundColor = [UIColor colorWithWhite:0.17 alpha:1]; tf.textColor = [UIColor whiteColor];
        tf.font = [UIFont systemFontOfSize:13]; tf.borderStyle = UITextBorderStyleRoundedRect;
        tf.tag = tagBase; tf.placeholder = [NSString stringWithFormat:@"max %d", maxV];
        [scroll addSubview:tf];
        [fields addObject:tf];
        y += 36;
    };

    [labels addObject:@"Level"];
    addRow(@"Level", [NSString stringWithFormat:@"%d", curLevel], 4000, 9999);
    addRow(@"Count", [NSString stringWithFormat:@"%d", curCount], 4001, 999999);
    addRow(@"LineID (chip)", [NSString stringWithFormat:@"%d", curLine], 4002, 9999);
    addRow(@"TraitID", [NSString stringWithFormat:@"%d", curTrait], 4003, 9999);
    addRow(@"ReforgeCount", [NSString stringWithFormat:@"%d", curReforge], 4004, 999);

    if (!isGem && nLines > 0) {
        uint8_t* idData = gearArrData(idsArr);
        uint8_t* rollData = gearArrData(rollsArr);
        UILabel* lh = [[UILabel alloc] initWithFrame:CGRectMake(12, y, 200, 22)];
        lh.text = [NSString stringWithFormat:@"GEAR LINES (%d) — ID + Roll", nLines];
        lh.textColor = [UIColor colorWithRed:0.5 green:0.85 blue:1.0 alpha:1]; lh.font = [UIFont boldSystemFontOfSize:12];
        [scroll addSubview:lh]; y += 26;
        for (int i = 0; i < nLines; i++) {
            int lv = readObInt(idData + i * 16);
            int rv = readObInt(rollData + i * 16);
            UILabel* ll = [[UILabel alloc] initWithFrame:CGRectMake(12, y + 4, 90, 26)];
            ll.text = [NSString stringWithFormat:@"Line %d", i + 1];
            ll.textColor = [UIColor whiteColor]; ll.font = [UIFont systemFontOfSize:11];
            [scroll addSubview:ll];
            UITextField* idf = [[UITextField alloc] initWithFrame:CGRectMake(104, y, 80, 28)];
            idf.text = [NSString stringWithFormat:@"%d", lv];
            idf.keyboardType = UIKeyboardTypeNumbersAndPunctuation; idf.borderStyle = UITextBorderStyleRoundedRect;
            idf.backgroundColor = [UIColor colorWithWhite:0.17 alpha:1]; idf.textColor = [UIColor whiteColor];
            idf.font = [UIFont systemFontOfSize:12]; idf.tag = 5000 + i * 2;
            [scroll addSubview:idf];
            UITextField* rf = [[UITextField alloc] initWithFrame:CGRectMake(190, y, 80, 28)];
            rf.text = [NSString stringWithFormat:@"%d", rv];
            rf.keyboardType = UIKeyboardTypeNumbersAndPunctuation; rf.borderStyle = UITextBorderStyleRoundedRect;
            rf.backgroundColor = [UIColor colorWithWhite:0.17 alpha:1]; rf.textColor = [UIColor whiteColor];
            rf.font = [UIFont systemFontOfSize:12]; rf.tag = 5001 + i * 2;
            [scroll addSubview:rf];
            [fields addObject:idf]; [fields addObject:rf];
            y += 34;
        }
    }

    UIButton* apply = [UIButton buttonWithType:UIButtonTypeSystem];
    apply.frame = CGRectMake(12, y + 8, ov.bounds.size.width - 24, 42);
    apply.backgroundColor = [UIColor colorWithRed:0.2 green:0.55 blue:0.95 alpha:1];
    apply.layer.cornerRadius = 8;
    [apply setTitle:@"ÁP DỤNG STATS" forState:UIControlStateNormal];
    [apply setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    [scroll addSubview:apply];
    y += 60;
    scroll.contentSize = CGSizeMake(ov.bounds.size.width, y);

    NQSHChooser* ctx = [[NQSHChooser alloc] init]; ctx.overlay = ov;
    [self.view addSubview:ov];
    objc_setAssociatedObject(self.view, "nqsh_input_ctx", ctx, OBJC_ASSOCIATION_RETAIN_NONATOMIC);

    NQSHBlockHolder* applyH = [[NQSHBlockHolder alloc] init];
    applyH.block = ^{
        int lvl = [((UITextField*)fields[0]).text intValue];
        int cnt = [((UITextField*)fields[1]).text intValue];
        int lid = [((UITextField*)fields[2]).text intValue];
        int tid = [((UITextField*)fields[3]).text intValue];
        int rfc = [((UITextField*)fields[4]).text intValue];
        int lc = (int)nLines;
        int lids[8] = {0}; int rolls[8] = {0};
        if (!isGem && lc > 0) {
            for (int i = 0; i < lc && i < 8; i++) {
                UITextField* a = (UITextField*)[scroll viewWithTag:5000 + i * 2];
                UITextField* b = (UITextField*)[scroll viewWithTag:5001 + i * 2];
                lids[i] = a ? [a.text intValue] : 0;
                rolls[i] = b ? [b.text intValue] : 0;
            }
        }
        [self applyEquipStats:one level:(lvl < 1 ? 1 : lvl) count:(cnt < 1 ? 1 : cnt) lineID:lid traitID:tid reforgeCount:rfc lineIds:lids rolls:rolls lineCount:(isGem ? 0 : lc)];
        call_method(eqData, il2cpp_object_get_class(eqData), "SaveEquipData", 0, NULL, NULL);
        [ov removeFromSuperview];
        [self toast:[NSString stringWithFormat:@"Đã áp dụng stats cho %d", itemId]];
    };
    objc_setAssociatedObject(apply, "nqsh_block", applyH, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [apply addTarget:self action:@selector(onButtonTap:) forControlEvents:UIControlEventTouchUpInside];
    NQSHBlockHolder* closeH = [[NQSHBlockHolder alloc] init];
    closeH.block = ^{ [ov removeFromSuperview]; };
    objc_setAssociatedObject(close, "nqsh_block", closeH, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [close addTarget:self action:@selector(onButtonTap:) forControlEvents:UIControlEventTouchUpInside];
}

#pragma mark - Grants

- (void)chooseTitle {
    NSMutableArray* titles = [NSMutableArray array];
    NSMutableArray* subs = [NSMutableArray array];
    for (NSArray* parts in catalog_lines([NSString stringWithUTF8String:kCatalogTITLES])) {
        if (parts.count < 2) continue;
        NSString* name = parts[1];
        NSString* rarity = parts.count >= 3 ? parts[2] : @"";
        NSString* attrs = parts.count >= 4 ? parts[3] : @"";
        [titles addObject:[NSString stringWithFormat:@"%@ — %@", parts[0], name]];
        [subs addObject:[NSString stringWithFormat:@"Rarity %@%@%@", rarity, attrs.length ? @" • " : @"", attrs]];
    }
    [NQSHChooser showInView:self.view title:@"CHỌN DANH HIỆU" items:titles subtitles:subs searchable:YES onPick:^(NSInteger idx) {
        if (idx < 0 || idx >= (NSInteger)titles.count) return;
        NSArray* parts = catalog_lines([NSString stringWithUTF8String:kCatalogTITLES])[idx];
        int tid = [parts[0] intValue];
        NSString* name = parts.count > 1 ? parts[1] : titles[idx];
        NSString* rarity = parts.count > 2 ? parts[2] : @"";
        NSString* attrs = parts.count > 3 ? parts[3] : @"";
        NSString* detail = [NSString stringWithFormat:@"Rarity %@%@%@", rarity, attrs.length ? @" • " : @"", attrs];
        [self showGrantInput:0 ident:tid name:name detail:detail];
    }];
}
- (void)chooseGrantsKind:(int)type {
    NSMutableArray* titles = [NSMutableArray array];
    NSMutableArray* subs = [NSMutableArray array];
    const char* blob = (type == 1) ? kCatalogFRAMES : kCatalogAVATARS;
    for (NSArray* parts in catalog_lines([NSString stringWithUTF8String:blob])) {
        if (parts.count < 2) continue;
        [titles addObject:[NSString stringWithFormat:@"%@ — %@", parts[0], parts[1]]];
        if (type == 1) {
            NSString* rarity = parts.count >= 3 ? parts[2] : @"";
            NSString* attrs = parts.count >= 4 ? parts[3] : @"";
            [subs addObject:[NSString stringWithFormat:@"Rarity %@%@%@", rarity, attrs.length ? @" • " : @"", attrs]];
        } else {
            [subs addObject:[NSString stringWithFormat:@"Rarity %@", parts.count >= 3 ? parts[2] : @""]];
        }
    }
    [NQSHChooser showInView:self.view title:(type == 1 ? @"CHỌN KHUNG" : @"CHỌN ẢNH ĐẠI DIỆN") items:titles subtitles:subs searchable:YES onPick:^(NSInteger idx) {
        if (idx < 0 || idx >= (NSInteger)titles.count) return;
        NSArray* parts = catalog_lines([NSString stringWithUTF8String:blob])[idx];
        int ident = [parts[0] intValue];
        NSString* name = parts.count > 1 ? parts[1] : titles[idx];
        NSString* detail = @"";
        if (type == 1) {
            NSString* rarity = parts.count > 2 ? parts[2] : @"";
            NSString* attrs = parts.count > 3 ? parts[3] : @"";
            detail = [NSString stringWithFormat:@"Rarity %@%@%@", rarity, attrs.length ? @" • " : @"", attrs];
        } else {
            detail = [NSString stringWithFormat:@"Rarity %@", parts.count > 2 ? parts[2] : @""];
        }
        [self showGrantInput:type ident:ident name:name detail:detail];
    }];
}
- (void)showGrantInput:(int)type ident:(int)ident name:(NSString*)name detail:(NSString*)detail {
    [self showNumberSheet:name subtitle:[NSString stringWithFormat:@"ID %d • %@", ident, detail] initial:@"1" applyTitle:@"Grant" onApply:^(NSString* text) {
        int times = [text intValue];
        if (times <= 0) { [self toast:@"Số lần không hợp lệ"]; return; }
        if (times > 1000) times = 1000;
        ensure_game_classes();
        for (int i = 0; i < times; i++) {
            if (type == 0) grant_title(ident);
            else if (type == 1) grant_frame(ident);
            else grant_avatar(ident);
        }
        [self toast:[NSString stringWithFormat:@"Grant %@ (%d) x%d", name, ident, times]];
    }];
}
- (void)promptCard {
    UIAlertController* ac = [UIAlertController alertControllerWithTitle:@"Thêm Card" message:@"Nhập Card ID" preferredStyle:UIAlertControllerStyleAlert];
    [ac addTextFieldWithConfigurationHandler:^(UITextField* tf) { tf.placeholder = @"Card ID"; tf.keyboardType = UIKeyboardTypeNumberPad; }];
    [ac addAction:[UIAlertAction actionWithTitle:@"Huỷ" style:UIAlertActionStyleCancel handler:nil]];
    [ac addAction:[UIAlertAction actionWithTitle:@"Tiếp" style:UIAlertActionStyleDefault handler:^(UIAlertAction* a) {
        int cid = [ac.textFields[0].text intValue]; if (cid <= 0) return;
        [self showNumberSheet:[NSString stringWithFormat:@"Card %d", cid] subtitle:@"Nhập số lượng" initial:@"1" applyTitle:@"Add Card" onApply:^(NSString* text) {
            int v = [text intValue]; if (v <= 0) v = 1;
            add_card(cid, v);
            [self toast:[NSString stringWithFormat:@"AddCard %d x%d", cid, v]];
        }];
    }]];
    [self presentViewController:ac animated:YES completion:nil];
}
- (void)promptLevel {
    ensure_game_classes(); Il2CppObject* save = getsave(); int cur = save ? (int)get_currency(save, @"GetMainLevel", NO) : 1;
    [self showNumberSheet:@"Main Level" subtitle:[NSString stringWithFormat:@"Hiện tại: %d", cur] initial:[NSString stringWithFormat:@"%d", cur] applyTitle:@"Set Level" onApply:^(NSString* text) {
        int v = [text intValue]; if (v <= 0) return;
        set_main_level(v);
        [self toast:[NSString stringWithFormat:@"SetLevel(%d)", v]];
    }];
}

#pragma mark - Misc

- (void)toast:(NSString*)msg { self.status.text = msg; LOG(@"menu: %@", msg); }
- (void)saveAndUpload {
    ensure_game_classes();
    Il2CppObject* save = getsave();
    if (!save) { [self toast:@"Chưa có LocalSave.Instance."]; return; }
    [self toast:@"Đang lưu + upload..."];
    force_save_and_upload();
    [self toast:@"Đã gọi lưu local + SetUserDataToServer"];
}
- (void)onButtonTap:(id)sender {
    id obj = objc_getAssociatedObject(sender, "nqsh_block");
    if ([obj isKindOfClass:[NQSHBlockHolder class]]) {
        NQSHBlockHolder* h = (NQSHBlockHolder*)obj;
        if (h.block) h.block();
    }
}
@end

// ---------------------------------------------------------------------------
// Overlay windows: menu (+20) and floating toggle button (+19)
// ---------------------------------------------------------------------------
@interface _NQSHMenuWindow : UIWindow
@end
@implementation _NQSHMenuWindow
- (UIView*)hitTest:(CGPoint)point withEvent:(UIEvent*)event {
    UIView* v = [super hitTest:point withEvent:event];
    return v == self ? nil : v;
}
@end

@interface _NQSHFloatWindow : UIWindow
@end
@implementation _NQSHFloatWindow
@end

static _NQSHMenuWindow* gMenuWindow = nil;
static NQSHMenuController* gMenuVC = nil;
static BOOL gMenuVisible = NO;
static _NQSHFloatWindow* gFloatWindow = nil;

static void showMenu(void);
static void hideMenu(void);
static void showFloatButton(void);

// iOS 13+ requires a window scene for overlay windows; fall back for older apps.
static UIWindow* create_overlay_window(Class cls, CGRect frame, CGFloat level) {
    UIWindow* w = nil;
    if (@available(iOS 13.0, *)) {
        for (UIScene* scene in [UIApplication sharedApplication].connectedScenes) {
            if ([scene isKindOfClass:[UIWindowScene class]]) {
                w = [[cls alloc] initWithWindowScene:(UIWindowScene*)scene];
                break;
            }
        }
    }
    if (!w) w = [[cls alloc] initWithFrame:frame];
    w.frame = frame;
    w.windowLevel = level;
    w.backgroundColor = [UIColor clearColor];
    return w;
}

static void showMenu(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (!gMenuWindow) {
            gMenuWindow = (_NQSHMenuWindow*)create_overlay_window([_NQSHMenuWindow class], [UIScreen mainScreen].bounds, UIWindowLevelAlert + 20);
            gMenuVC = [[NQSHMenuController alloc] init];
            gMenuWindow.rootViewController = gMenuVC;
        }
        gMenuWindow.frame = [UIScreen mainScreen].bounds;
        gMenuWindow.hidden = NO;
        gMenuVisible = YES;
        [gMenuWindow makeKeyAndVisible];
    });
}
static void hideMenu(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        gMenuVisible = NO;
        gMenuWindow.hidden = YES;
        for (UIWindow* w in [UIApplication sharedApplication].windows) {
            if (w != gMenuWindow && w != gFloatWindow && !w.hidden) { [w makeKeyWindow]; break; }
        }
    });
}

@interface NQSHFloatController : UIViewController
@end
@implementation NQSHFloatController
- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor clearColor];
    UIButton* b = [UIButton buttonWithType:UIButtonTypeSystem];
    b.frame = self.view.bounds;
    b.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [b setTitle:@"NQ" forState:UIControlStateNormal];
    [b setTitleColor:[UIColor colorWithRed:1.0 green:0.85 blue:0.2 alpha:1.0] forState:UIControlStateNormal];
    b.titleLabel.font = [UIFont boldSystemFontOfSize:13];
    b.backgroundColor = [UIColor colorWithWhite:0.08 alpha:0.8];
    b.layer.cornerRadius = 24;
    b.layer.masksToBounds = YES;
    b.layer.borderWidth = 1.5;
    b.layer.borderColor = [UIColor colorWithRed:1.0 green:0.85 blue:0.2 alpha:0.9].CGColor;
    [b addTarget:self action:@selector(toggleMenu) forControlEvents:UIControlEventTouchUpInside];
    UIPanGestureRecognizer* pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(onPan:)];
    [b addGestureRecognizer:pan];
    [self.view addSubview:b];
}
- (void)toggleMenu {
    if (gMenuVisible) hideMenu(); else showMenu();
}
- (void)onPan:(UIPanGestureRecognizer*)pan {
    UIWindow* win = self.view.window;
    if (!win) return;
    CGPoint t = [pan translationInView:nil];
    CGPoint c = win.center;
    c.x += t.x; c.y += t.y;
    CGSize sz = win.bounds.size;
    CGRect screen = [UIScreen mainScreen].bounds;
    c.x = MAX(sz.width / 2 + 4, MIN(screen.size.width - sz.width / 2 - 4, c.x));
    c.y = MAX(sz.height / 2 + 30, MIN(screen.size.height - sz.height / 2 - 30, c.y));
    win.center = c;
    [pan setTranslation:CGPointZero inView:nil];
}
@end

static void showFloatButton(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (!gFloatWindow) {
            CGFloat sz = 48;
            CGFloat topInset = 0;
            if (@available(iOS 11.0, *)) {
                UIWindow* kw = [UIApplication sharedApplication].keyWindow;
                if (kw) topInset = kw.safeAreaInsets.top;
            }
            CGFloat y = topInset + 70;
            if (y < 70) y = 70;
            CGRect f = CGRectMake([UIScreen mainScreen].bounds.size.width - sz - 10, y, sz, sz);
            gFloatWindow = (_NQSHFloatWindow*)create_overlay_window([_NQSHFloatWindow class], f, UIWindowLevelAlert + 19);
            gFloatWindow.rootViewController = [[NQSHFloatController alloc] init];
        }
        gFloatWindow.hidden = NO;
    });
}

static void setup_menu_hooks(void) {
    static BOOL once = NO;
    if (once) return;
    once = YES;
    [[NSNotificationCenter defaultCenter] addObserverForName:UIApplicationDidBecomeActiveNotification object:nil queue:[NSOperationQueue mainQueue] usingBlock:^(NSNotification* n) {
        showFloatButton();
    }];
    [[NSNotificationCenter defaultCenter] addObserverForName:@"NQSHMenuShouldHide" object:nil queue:[NSOperationQueue mainQueue] usingBlock:^(NSNotification* n) {
        hideMenu();
    }];
    // Retry a few times after launch in case the scene/window is not ready yet.
    for (int i = 0; i < 10; i++) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)((0.8 + i) * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            showFloatButton();
        });
    }
}

static uintptr_t find_unity_base(void) {
    for (uint32_t i = 0; i < _dyld_image_count(); i++) {
        const char* name = _dyld_get_image_name(i);
        if (name && strstr(name, "UnityFramework.framework/UnityFramework")) {
            return (uintptr_t)_dyld_get_image_header(i);
        }
    }
    // Fallback: use il2cpp_domain_get symbol address
    if (!il2cpp_domain_get) resolve_il2cpp();
    if (il2cpp_domain_get) {
        Dl_info info;
        if (dladdr((void*)il2cpp_domain_get, &info) && info.dli_fbase)
            return (uintptr_t)info.dli_fbase;
    }
    return 0;
}

__attribute__((constructor)) static void nqsh_init(void) {
    @autoreleasepool {
        resolve_il2cpp();
        gUnityBase = find_unity_base();
        LOG(@"constructor: UnityFramework base = 0x%lx", (unsigned long)gUnityBase);
        if (gUnityBase) {
            hook_anticheat();
        } else {
            LOG(@"ERROR: UnityFramework base not found; hooks not installed");
        }
        setup_menu_hooks();
        showFloatButton();
    }
}
