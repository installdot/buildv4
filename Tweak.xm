// NQSHMenu.xm — iOS tweak menu for Nam Quoc Son Ha (co.imba.namquocsonha)
// Target: UnityFramework.framework (IL2CPP), app version 1.23.6211 / build 6211
//
// Features:
//  - Floating draggable "NQ" button toggles a portrait cheat menu (UIKit overlay window).
//  - Full player data view: dumps every sync-key object as JSON (localsave, localequip, localhero, ...)
//    plus live currency readouts.
//  - Edit/set/add currencies, add any ConfigEquipStat item/equip (ID + count), grant avatar/frame/title,
//    unlock all heroes in the hero list, add cards, set main level.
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
#define RVA_PLAYFAB_EXEC_CLOUDSCRIPT      0x2318360  // PlayFabManager.ExecuteCloudScript(this, string name, object params, Action<bool,object> cb)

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
static void (*il2cpp_field_get_value)(Il2CppField*, void*, void*);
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

static uintptr_t gUnityBase = 0;
static Il2CppImage* gAssemblyImage = NULL;
static Il2CppImage* gCoreImage = NULL;

#define LOG(fmt, ...) NSLog((@"[NQSH] " fmt), ##__VA_ARGS__)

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
            if (tn) free(tn);
            if (!ok) continue;
        }
        return m;
    }
    return NULL;
}

static NSString* nsstr(Il2CppString* s) {
    if (!s) return nil;
    int32_t len = il2cpp_string_length(s);
    uint16_t* ch = il2cpp_string_chars(s);
    if (!ch || len <= 0) return @"";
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

static void h_reportCode(int code) {
    LOG(@"anti-cheat ReportCode(%d) blocked", code);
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

    MSHookFunction(reportCode, (void*)h_reportCode, (void**)&orig_reportCode);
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
static BOOL add_item(int itemId, int count) {
    Il2CppObject* save = getsave();
    if (!save || !gDropModelClass) return NO;
    NSString* s = [NSString stringWithFormat:@"3,%d,%d", itemId, count > 0 ? count : 1];
    Il2CppString* is = istr(s);
    void* args[1] = { &is };
    Il2CppObject* drop = call_method(NULL, gDropModelClass, "GetDropData", 1, args, NULL);
    if (!drop) { LOG(@"GetDropData failed for %@", s); return NO; }
    void* a2[1] = { &drop };
    call_method(save, gLocalSaveClass, "AddProp", 1, a2, "DropData");
    LOG(@"AddProp(%@) done", s);
    return YES;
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
static BOOL unlock_hero(int heroId) {
    Il2CppObject* save = getsave();
    int32_t v = heroId; void* args[1] = { &v };
    call_method(save, gLocalSaveClass, "BuyHero", 1, args, NULL);
    return YES;
}
static BOOL set_main_level(int level) {
    Il2CppObject* save = getsave();
    int32_t v = level; void* args[1] = { &v };
    call_method(save, gLocalSaveClass, "SetLevel", 1, args, NULL);
    return YES;
}

// Unlock every hero present in HeroData.heros where IsUnlock == false.
static int unlock_all_heroes(void) {
    Il2CppObject* save = getsave();
    if (!save || !gLocalSaveClass) return 0;
    // Use get_mHero getter
    Il2CppObject* heroData = call_method(save, gLocalSaveClass, "get_mHero", 0, NULL, NULL);
    if (!heroData) return 0;
    Il2CppClass* hdClass = il2cpp_object_get_class(heroData);
    Il2CppField* f = il2cpp_class_get_field_from_name(hdClass, "heros");
    if (!f) return 0;
    Il2CppObject* list = il2cpp_field_get_value_object(f, heroData);
    if (!list) return 0;
    void* itemsArr = *(void**)((uint8_t*)list + 0x10);
    int32_t size = *(int32_t*)((uint8_t*)list + 0x18);
    if (!itemsArr || size <= 0) return 0;
    void* vec = *(void**)((uint8_t*)itemsArr + 0x20);
    Il2CppClass* heroOneClass = find_class("", "LocalSave.HeroOne");
    int unlocked = 0;
    for (int32_t i = 0; i < size; i++) {
        Il2CppObject* h = *(Il2CppObject**)((uint8_t*)vec + i * 8);
        if (!h) continue;
        if (!heroOneClass) heroOneClass = il2cpp_object_get_class(h);
        Il2CppField* fid = il2cpp_class_get_field_from_name(heroOneClass, "HeroID");
        Il2CppField* fis = il2cpp_class_get_field_from_name(heroOneClass, "IsUnlock");
        int32_t heroID = 0; uint8_t isUnlock = 0;
        if (fid) il2cpp_field_get_value(fid, h, &heroID);
        if (fis) il2cpp_field_get_value(fis, h, &isUnlock);
        if (heroID != 0 && !isUnlock) {
            unlock_hero(heroID);
            unlocked++;
        }
    }
    LOG(@"unlocked %d heroes", unlocked);
    return unlocked;
}

// --- full data / JSON -------------------------------------------------------
static NSString* json_for_object(Il2CppObject* obj) {
    if (!obj || !gJsonConvertClass) return nil;
    void* args[1] = { &obj };
    Il2CppObject* r = call_method(NULL, gJsonConvertClass, "SerializeObject", 1, args, NULL);
    if (!r) return nil;
    return nsstr((Il2CppString*)r);
}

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

static NSString* json_for_key(NSString* key) {
    NSArray* keys = get_sync_key_list();
    for (NSArray* kv in keys) {
        if ([kv[0] isEqualToString:key]) {
            Il2CppObject* obj = (Il2CppObject*)[kv[1] pointerValue];
            return json_for_object(obj);
        }
    }
    return nil;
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
// Menu UI
// ---------------------------------------------------------------------------
// Block holder so buttons can keep their action block without ARC-only casts.
@interface NQSHBlockHolder : NSObject
@property (nonatomic, copy) void (^block)(void);
@end
@implementation NQSHBlockHolder
@end

@interface NQSHMenuController : UIViewController
@property (nonatomic, strong) UIScrollView* scroll;
@property (nonatomic, strong) UIStackView* stack;
@property (nonatomic, strong) UILabel* status;
@property (nonatomic, strong) UITextView* jsonView;
@property (nonatomic, strong) NSMutableDictionary<NSString*, UITextField*>* currencyFields;
@property (nonatomic, strong) NSMutableDictionary<NSString*, NSNumber*>* currencyKinds;
@property (nonatomic, strong) NSMutableDictionary<NSString*, NSString*>* currencyGetters;
@property (nonatomic, strong) NSMutableDictionary<NSString*, NSNumber*>* currencyIsLong;
@end

@implementation NQSHMenuController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor colorWithWhite:0.06 alpha:0.97];
    self.currencyFields = [NSMutableDictionary dictionary];
    self.currencyKinds = [NSMutableDictionary dictionary];
    self.currencyGetters = [NSMutableDictionary dictionary];
    self.currencyIsLong = [NSMutableDictionary dictionary];

    // Header row
    UIView* header = [[UIView alloc] init];
    header.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:header];
    UILabel* title = [[UILabel alloc] init];
    title.text = @"NQSH Cheat Menu";
    title.font = [UIFont boldSystemFontOfSize:20];
    title.textColor = [UIColor colorWithRed:1.0 green:0.85 blue:0.2 alpha:1.0];
    title.translatesAutoresizingMaskIntoConstraints = NO;
    [header addSubview:title];
    UIButton* closeBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    [closeBtn setTitle:@"Đóng" forState:UIControlStateNormal];
    closeBtn.titleLabel.font = [UIFont boldSystemFontOfSize:16];
    closeBtn.translatesAutoresizingMaskIntoConstraints = NO;
    [closeBtn addTarget:self action:@selector(closeMenu) forControlEvents:UIControlEventTouchUpInside];
    [header addSubview:closeBtn];
    [NSLayoutConstraint activateConstraints:@[
        [header.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor],
        [header.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [header.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [header.heightAnchor constraintEqualToConstant:44],
        [title.leadingAnchor constraintEqualToAnchor:header.leadingAnchor constant:12],
        [title.centerYAnchor constraintEqualToAnchor:header.centerYAnchor],
        [closeBtn.trailingAnchor constraintEqualToAnchor:header.trailingAnchor constant:-12],
        [closeBtn.centerYAnchor constraintEqualToAnchor:header.centerYAnchor],
    ]];

    self.scroll = [[UIScrollView alloc] init];
    self.scroll.translatesAutoresizingMaskIntoConstraints = NO;
    self.scroll.alwaysBounceVertical = YES;
    [self.view addSubview:self.scroll];
    [NSLayoutConstraint activateConstraints:@[
        [self.scroll.topAnchor constraintEqualToAnchor:header.bottomAnchor],
        [self.scroll.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [self.scroll.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [self.scroll.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],
    ]];

    self.stack = [[UIStackView alloc] init];
    self.stack.axis = UILayoutConstraintAxisVertical;
    self.stack.spacing = 6;
    self.stack.alignment = UIStackViewAlignmentFill;
    self.stack.translatesAutoresizingMaskIntoConstraints = NO;
    [self.scroll addSubview:self.stack];
    [NSLayoutConstraint activateConstraints:@[
        [self.stack.topAnchor constraintEqualToAnchor:self.scroll.topAnchor constant:8],
        [self.stack.leadingAnchor constraintEqualToAnchor:self.scroll.leadingAnchor constant:10],
        [self.stack.trailingAnchor constraintEqualToAnchor:self.scroll.trailingAnchor constant:-10],
        [self.stack.bottomAnchor constraintEqualToAnchor:self.scroll.bottomAnchor constant:-24],
        [self.stack.widthAnchor constraintEqualToAnchor:self.scroll.widthAnchor constant:-20],
    ]];

    self.status = [[UILabel alloc] init];
    self.status.text = @"Sẵn sàng. Chạm nút NQ để đóng/mở.";
    self.status.numberOfLines = 0;
    self.status.font = [UIFont systemFontOfSize:11];
    self.status.textColor = [UIColor colorWithRed:0.3 green:1.0 blue:0.4 alpha:1.0];
    [self.stack addArrangedSubview:self.status];

    [self addButton:@"Làm mới dữ liệu" action:@selector(refreshAll)];

    // ---- Overview (getters) ----
    [self addSection:@"TỔNG QUAN DỮ LIỆU"];
    NSArray* summary = @[
        @[@"Vàng (Bạc)", @"GetGold", @YES],
        @[@"Kim cương (Vàng)", @"GetDiamond", @YES],
        @[@"Lương Thảo", @"GetKey", @NO],
        @[@"Vé Tháp", @"GetTowerTicket", @NO],
        @[@"Vé Vòng quay", @"GetLuckyWheelTicket", @NO],
        @[@"Vé Tranh Hùng", @"GetPvPTicket", @NO],
        @[@"Ngà Voi", @"GetIvory", @YES],
        @[@"Ấn Quang Vinh", @"GetGlorySeal", @YES],
        @[@"Khế Vàng", @"GetJadeToken", @NO],
        @[@"Cuốc", @"GetIslandPickaxe", @NO],
        @[@"Dưa Hấu", @"GetWatermelon", @NO],
        @[@"Chuông Giáng Sinh", @"GetXmasBell", @NO],
        @[@"Bông Tuyết", @"GetXmasSnowflake", @NO],
        @[@"Vượt Ải Nhanh", @"GetQuickBattleAttemps", @NO],
        @[@"Cấp tài khoản", @"GetMainLevel", @NO],
        @[@"Kinh nghiệm", @"GetExp", @YES],
        @[@"Điểm", @"GetScore", @NO],
        @[@"Reborn", @"GetRebornCount", @NO],
    ];
    for (NSArray* row in summary) {
        [self addCurrencyRow:row[0] getter:row[1] isLong:[row[2] boolValue]];
    }

    [self addSection:@"CHỈNH TIỀN TỆ (đặt giá trị tuyệt đối)"];
    [self addButton:@"Áp dụng tất cả ô tiền tệ" action:@selector(applyAllCurrency)];

    // Map row titles to kinds/setters
    self.currencyKinds[@"Vàng (Bạc)"] = @(CK_GOLD_LONG);
    self.currencyKinds[@"Kim cương (Vàng)"] = @(CK_DIAMOND_LONG);
    self.currencyKinds[@"Lương Thảo"] = @(CK_KEY_LONG);
    self.currencyKinds[@"Vé Tháp"] = @(CK_TOWER_INT);
    self.currencyKinds[@"Vé Vòng quay"] = @(CK_LUCKY_INT);
    self.currencyKinds[@"Vé Tranh Hùng"] = @(CK_PVP_INT);
    self.currencyKinds[@"Ngà Voi"] = @(CK_IVORY_LONG);
    self.currencyKinds[@"Ấn Quang Vinh"] = @(CK_GLORY_LONG);
    self.currencyKinds[@"Khế Vàng"] = @(CK_JADE_INT);
    self.currencyKinds[@"Cuốc"] = @(CK_ISLAND_INT);
    self.currencyKinds[@"Dưa Hấu"] = @(CK_WATERMELON_INT);
    self.currencyKinds[@"Chuông Giáng Sinh"] = @(CK_XMASBELL_INT);
    self.currencyKinds[@"Bông Tuyết"] = @(CK_XMASSnow_INT);
    self.currencyKinds[@"Vượt Ải Nhanh"] = @(CK_QUICK_INT);

    // ---- Item add ----
    [self addSection:@"THÊM VẬT PHẨM / TRANG BỊ (ConfigEquipStat ID)"];
    UITextField* itemIdField = [self makeField:@"Item ID (vd 30101, 1000100, 30302)"];
    UITextField* itemCountField = [self makeField:@"Số lượng (count)"];
    itemCountField.text = @"1";
    [self.stack addArrangedSubview:itemIdField];
    [self.stack addArrangedSubview:itemCountField];
    NQSHMenuController* weakSelf = self; // strong capture: build may not enable ARC
    UIButton* addItemBtn = [self makeButton:@"Thêm item/equip" actionBlock:^{
        NQSHMenuController* s = weakSelf; if (!s) return;
        int iid = [itemIdField.text intValue];
        int cnt = [itemCountField.text intValue]; if (cnt <= 0) cnt = 1;
        if (iid <= 0) { s.status.text = @"Item ID không hợp lệ"; return; }
        add_item(iid, cnt);
        s.status.text = [NSString stringWithFormat:@"Đã thêm item %d x%d", iid, cnt];
        [s refreshAll];
    }];
    [self.stack addArrangedSubview:addItemBtn];

    // ---- Grants ----
    [self addSection:@"MỞ KHOÁ / THÊM KHÁC"];
    [self addButton:@"Mở khoá tất cả Hero" action:@selector(unlockAllHeroes)];
    UITextField* avatarField = [self makeField:@"Avatar ID"];
    UIButton* avBtn = [self makeButton:@"Grant Avatar" actionBlock:^{
        int v = [avatarField.text intValue]; if (v) grant_avatar(v);
        weakSelf.status.text = [NSString stringWithFormat:@"GrantAvatar(%d)", v];
    }];
    [self.stack addArrangedSubview:avatarField]; [self.stack addArrangedSubview:avBtn];
    UITextField* frameField = [self makeField:@"Frame ID"];
    UIButton* frBtn = [self makeButton:@"Grant Frame" actionBlock:^{
        int v = [frameField.text intValue]; if (v) grant_frame(v);
        weakSelf.status.text = [NSString stringWithFormat:@"GrantFrame(%d)", v];
    }];
    [self.stack addArrangedSubview:frameField]; [self.stack addArrangedSubview:frBtn];
    UITextField* titleField = [self makeField:@"Title ID"];
    UIButton* tiBtn = [self makeButton:@"Grant Title" actionBlock:^{
        int v = [titleField.text intValue]; if (v) grant_title(v);
        weakSelf.status.text = [NSString stringWithFormat:@"GrantTitle(%d)", v];
    }];
    [self.stack addArrangedSubview:titleField]; [self.stack addArrangedSubview:tiBtn];
    UITextField* cardIdField = [self makeField:@"Card ID"];
    UITextField* cardCntField = [self makeField:@"Card count"]; cardCntField.text = @"1";
    UIButton* cardBtn = [self makeButton:@"Add Card" actionBlock:^{
        int cid = [cardIdField.text intValue]; int cc = [cardCntField.text intValue]; if (cc <= 0) cc = 1;
        if (cid) add_card(cid, cc);
        weakSelf.status.text = [NSString stringWithFormat:@"AddCard(%d,%d)", cid, cc];
    }];
    [self.stack addArrangedSubview:cardIdField]; [self.stack addArrangedSubview:cardCntField]; [self.stack addArrangedSubview:cardBtn];
    UITextField* lvlField = [self makeField:@"Main Level"]; lvlField.text = @"100";
    UIButton* lvlBtn = [self makeButton:@"Set Main Level" actionBlock:^{
        int v = [lvlField.text intValue]; if (v > 0) set_main_level(v);
        weakSelf.status.text = [NSString stringWithFormat:@"SetLevel(%d)", v];
    }];
    [self.stack addArrangedSubview:lvlField]; [self.stack addArrangedSubview:lvlBtn];

    // ---- Save + Upload ----
    [self addSection:@"LƯU & UPLOAD LÊN SERVER"];
    [self addButton:@"Lưu local + Upload Cloud (Force Sync)" action:@selector(saveAndUpload)];

    // ---- Full JSON ----
    [self addSection:@"XEM FULL DATA (JSON)"];
    NSArray* keyButtons = @[@"localsave", @"localequip", @"localhero", @"localgeneral",
                            @"localbattlepass", @"localdailymission", @"localevent",
                            @"localrecurringevent", @"localchantinh", @"localconquest",
                            @"localkhoacu", @"localminigame", @"localpurchase"];
    for (NSString* key in keyButtons) {
        UIButton* b = [self makeButton:[NSString stringWithFormat:@"Xem %@", key] actionBlock:^{
            NQSHMenuController* s = weakSelf;
            if (!s) return;
            NSString* js = json_for_key(key);
            if (!js) { s.status.text = [NSString stringWithFormat:@"Không có dữ liệu cho %@", key]; return; }
            s.jsonView.text = js;
            s.status.text = [NSString stringWithFormat:@"%@: %lu bytes", key, (unsigned long)js.length];
        }];
        [self.stack addArrangedSubview:b];
    }
    UITextView* tv = [[UITextView alloc] init];
    tv.editable = NO;
    tv.backgroundColor = [UIColor colorWithWhite:0.12 alpha:1];
    tv.textColor = [UIColor whiteColor];
    tv.font = [UIFont fontWithName:@"Menlo" size:10] ?: [UIFont systemFontOfSize:10];
    [NSLayoutConstraint activateConstraints:@[[tv.heightAnchor constraintEqualToConstant:260]]];
    tv.text = @"(Chọn một key ở trên để xem JSON)";
    self.jsonView = tv;
    [self.stack addArrangedSubview:tv];

    [self refreshAll];
}

- (void)closeMenu {
    // handled by overlay controller via notification
    [[NSNotificationCenter defaultCenter] postNotificationName:@"NQSHMenuShouldHide" object:nil];
}

- (void)addSection:(NSString*)title {
    UILabel* l = [[UILabel alloc] init];
    l.text = [NSString stringWithFormat:@"\n=== %@ ===", title];
    l.font = [UIFont boldSystemFontOfSize:13];
    l.textColor = [UIColor colorWithRed:1.0 green:0.6 blue:0.1 alpha:1.0];
    [self.stack addArrangedSubview:l];
}

- (UIButton*)makeButton:(NSString*)title actionBlock:(void (^)(void))block {
    UIButton* b = [UIButton buttonWithType:UIButtonTypeSystem];
    [b setTitle:title forState:UIControlStateNormal];
    b.titleLabel.font = [UIFont systemFontOfSize:13];
    [b setTitleColor:[UIColor colorWithRed:0.3 green:0.65 blue:1.0 alpha:1.0] forState:UIControlStateNormal];
    b.backgroundColor = [UIColor colorWithWhite:0.16 alpha:1];
    b.contentEdgeInsets = UIEdgeInsetsMake(4, 8, 4, 8);
    b.layer.cornerRadius = 6;
    // Store block in associated object
    NQSHBlockHolder* holder = [[NQSHBlockHolder alloc] init];
    holder.block = block;
    objc_setAssociatedObject(b, "nqsh_block", holder, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [b addTarget:self action:@selector(onButtonTap:) forControlEvents:UIControlEventTouchUpInside];
    return b;
}
- (void)onButtonTap:(UIButton*)sender {
    id obj = objc_getAssociatedObject(sender, "nqsh_block");
    if ([obj isKindOfClass:[NQSHBlockHolder class]]) {
        NQSHBlockHolder* holder = (NQSHBlockHolder*)obj;
        if (holder.block) holder.block();
    }
}
- (void)addButton:(NSString*)title action:(SEL)sel {
    UIButton* b = [UIButton buttonWithType:UIButtonTypeSystem];
    [b setTitle:title forState:UIControlStateNormal];
    b.titleLabel.font = [UIFont systemFontOfSize:13];
    [b setTitleColor:[UIColor colorWithRed:0.3 green:0.65 blue:1.0 alpha:1.0] forState:UIControlStateNormal];
    b.backgroundColor = [UIColor colorWithWhite:0.16 alpha:1];
    b.contentEdgeInsets = UIEdgeInsetsMake(4, 8, 4, 8);
    b.layer.cornerRadius = 6;
    [b addTarget:self action:sel forControlEvents:UIControlEventTouchUpInside];
    [self.stack addArrangedSubview:b];
}

- (UITextField*)makeField:(NSString*)placeholder {
    UITextField* t = [[UITextField alloc] init];
    t.placeholder = placeholder;
    t.borderStyle = UITextBorderStyleRoundedRect;
    t.backgroundColor = [UIColor colorWithWhite:0.15 alpha:1];
    t.textColor = [UIColor whiteColor];
    t.font = [UIFont systemFontOfSize:13];
    t.keyboardType = UIKeyboardTypeNumbersAndPunctuation;
    t.autocorrectionType = UITextAutocorrectionTypeNo;
    t.autocapitalizationType = UITextAutocapitalizationTypeNone;
    return t;
}

- (void)addCurrencyRow:(NSString*)title getter:(NSString*)getter isLong:(BOOL)isLong {
    UIView* row = [[UIView alloc] init];
    UILabel* l = [[UILabel alloc] init];
    l.text = title;
    l.textColor = [UIColor whiteColor];
    l.font = [UIFont systemFontOfSize:12];
    l.translatesAutoresizingMaskIntoConstraints = NO;
    UITextField* f = [self makeField:@"value"];
    f.translatesAutoresizingMaskIntoConstraints = NO;
    [row addSubview:l];
    [row addSubview:f];
    [NSLayoutConstraint activateConstraints:@[
        [row.heightAnchor constraintEqualToConstant:32],
        [l.leadingAnchor constraintEqualToAnchor:row.leadingAnchor],
        [l.centerYAnchor constraintEqualToAnchor:row.centerYAnchor],
        [l.widthAnchor constraintEqualToConstant:140],
        [f.leadingAnchor constraintEqualToAnchor:l.trailingAnchor constant:6],
        [f.trailingAnchor constraintEqualToAnchor:row.trailingAnchor],
        [f.centerYAnchor constraintEqualToAnchor:row.centerYAnchor],
        [f.heightAnchor constraintEqualToConstant:28],
    ]];
    [self.stack addArrangedSubview:row];
    self.currencyFields[title] = f;
    self.currencyGetters[title] = getter;
    self.currencyIsLong[title] = @(isLong);
}

- (void)refreshAll {
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        // Reading game state must happen on main thread for IL2CPP objects
        dispatch_async(dispatch_get_main_queue(), ^{
            ensure_game_classes();
            Il2CppObject* save = getsave();
            if (!save) { self.status.text = @"Chưa có LocalSave.Instance (vào game trước)."; return; }
            for (NSString* title in self.currencyFields) {
                UITextField* f = self.currencyFields[title];
                NSString* getter = self.currencyGetters[title];
                BOOL isLong = [self.currencyIsLong[title] boolValue];
                int64_t cur = get_currency(save, getter, isLong);
                f.text = [NSString stringWithFormat:@"%lld", cur];
            }
            self.status.text = @"Đã đọc dữ liệu người chơi.";
        });
    });
}

- (void)applyAllCurrency {
    ensure_game_classes();
    Il2CppObject* save = getsave();
    if (!save) { self.status.text = @"Chưa có LocalSave.Instance."; return; }
    NSMutableArray* changed = [NSMutableArray array];
    for (NSString* title in self.currencyFields) {
        NSNumber* kindN = self.currencyKinds[title];
        if (!kindN) continue; // overview-only fields (Level/Exp/Score/Reborn) are read-only here
        UITextField* f = self.currencyFields[title];
        if (f.text.length == 0) continue;
        int64_t target = [f.text longLongValue];
        // only apply fields that were changed by user
        NSString* getter = self.currencyGetters[title];
        BOOL isLong = [self.currencyIsLong[title] boolValue];
        int64_t cur = get_currency(save, getter, isLong);
        if (target == cur) continue;
        set_currency_abs(save, (CurrencyKind)[kindN intValue], target, title);
        [changed addObject:title];
    }
    self.status.text = changed.count ? [NSString stringWithFormat:@"Đã áp dụng: %@", [changed componentsJoinedByString:@", "]]
                                     : @"Không có thay đổi.";
}

- (void)unlockAllHeroes {
    ensure_game_classes();
    int n = unlock_all_heroes();
    self.status.text = [NSString stringWithFormat:@"Đã mở khoá %d hero", n];
}

- (void)saveAndUpload {
    ensure_game_classes();
    Il2CppObject* save = getsave();
    if (!save) { self.status.text = @"Chưa có LocalSave.Instance."; return; }
    self.status.text = @"Đang lưu + upload...";
    // save on main thread; upload call also main thread safe.
    force_save_and_upload();
    self.status.text = @"Đã gọi lưu local + SetUserDataToServer. Xem log [NQSH] / [DataSync].";
    [self refreshAll];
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
@property (nonatomic, retain) UIButton* btn;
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
    self.btn = b;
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
