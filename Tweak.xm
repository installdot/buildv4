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
    "30101|Bản Vẽ Vũ Khí|0|2\n30102|Bản Vẽ Giáp|1|2\n30103|Bản Vẽ Mũ|2|2\n30104|Bản Vẽ Giày|3|2\n30105|Bản Vẽ Nhẫn|4|2\n30106|Bản Vẽ Ấn|5|2\n30201|Tinh Hoa Thiên Phú|9|2\n30302|Hỏa Long Tướng Quân - Mảnh Cường Hóa|7|2\n30303|Thiết Thương Vệ - Mảnh Cường Hóa|7|2\n30304|Phong Trận Sư - Mảnh Cường Hóa|7|2\n30305|Thủy Sư - Mảnh Cường Hóa|7|2\n30306|Hoàng Kim Tướng Quân - Mảnh Cường Hóa|7|2\n30307|Thần Tiễn - Mảnh Cường Hóa|7|2\n30310|Cầm Sư - Mảnh Cường Hóa|7|2\n30309|Thiên Lôi Sứ - Mảnh Cường Hóa|7|2\n30311|Quản Tượng Sư - Mảnh Cường Hóa|7|2\n30701|Mảnh Kim Tinh|7|2\n30702|Mảnh Thủy Tinh|7|2\n30703|Mảnh Sơn Tinh|7|2\n30704|Mảnh Mộc Tinh|7|2\n30705|Mảnh Kim Quang Tiễn|7|2\n30706|Mảnh Thanh Mộc Tiễn|7|2\n30707|Mảnh Hàn Băng Tiễn|7|2\n30708|Mảnh Liệt Hỏa Tiễn|7|2\n30709|Mảnh Hoàng Thổ Tiễn|7|2\n30710|Mảnh Hỏa Tinh|7|2\n30901|Quặng Trùng Luyện|9|4\n30902|Huyền Thiết|9|5\n31001|Reroll Pot Chip|9|4\n1000100|Vũ Khí Thường|11|0\n1010100|Giáp Thường|11|0\n1020100|Mũ Thường|11|0\n1030100|Giày Thường|11|0\n1040100|Nhẫn Thường|11|0\n1050100|Ấn Thường|11|0\n1000101|Vũ Khí Thường|0|1\n1000102|Vũ Khí Tốt|0|2\n1000103|Vũ Khí Hiếm|0|3\n1000104|Vũ Khí Sử Thi|0|4\n1000105|Vũ Khí Huyền Thoại|0|5\n1000201|Vũ Khí Thường|0|1\n1000202|Vũ Khí Tốt|0|2\n1000203|Vũ Khí Hiếm|0|3\n1000204|Vũ Khí Sử Thi|0|4\n1000205|Vũ Khí Huyền Thoại|0|5\n1000301|Vũ Khí Thường|0|1\n1000302|Vũ Khí Tốt|0|2\n1000303|Vũ Khí Hiếm|0|3\n1000304|Vũ Khí Sử Thi|0|4\n1000305|Vũ Khí Huyền Thoại|0|5\n1000401|Vũ Khí Thường|0|1\n1000402|Vũ Khí Tốt|0|2\n1000403|Vũ Khí Hiếm|0|3\n1000404|Vũ Khí Sử Thi|0|4\n1000405|Vũ Khí Huyền Thoại|0|5\n1000406|Vũ Khí Tối Thượng|0|6\n1000407|Vũ Khí Thần Thánh|0|7\n1000501|Vũ Khí Thường|0|1\n1000502|Vũ Khí Tốt|0|2\n1000503|Vũ Khí Hiếm|0|3\n1000504|Vũ Khí Sử Thi|0|4\n1000505|Vũ Khí Huyền Thoại|0|5\n1000506|Vũ"
    " Khí Tối Thượng|0|6\n1000507|Vũ Khí Thần Thánh|0|7\n1000601|Vũ Khí Thường|0|1\n1000602|Vũ Khí Tốt|0|2\n1000603|Vũ Khí Hiếm|0|3\n1000604|Vũ Khí Sử Thi|0|4\n1000605|Vũ Khí Huyền Thoại|0|5\n1000606|Vũ Khí Tối Thượng|0|6\n1000607|Vũ Khí Thần Thánh|0|7\n1000701|Vũ Khí Thường|0|1\n1000702|Vũ Khí Tốt|0|2\n1000703|Vũ Khí Hiếm|0|3\n1000704|Vũ Khí Sử Thi|0|4\n1000705|Vũ Khí Huyền Thoại|0|5\n1000706|Vũ Khí Tối Thượng|0|6\n1000707|Vũ Khí Thần Thánh|0|7\n1010101|Giáp Thường|1|1\n1010102|Giáp Tốt|1|2\n1010103|Giáp Hiếm|1|3\n1010104|Giáp Sử Thi|1|4\n1010105|Giáp Huyền Thoại|1|5\n1010201|Giáp Thường|1|1\n1010202|Giáp Tốt|1|2\n1010203|Giáp Hiếm|1|3\n1010204|Giáp Sử Thi|1|4\n1010205|Giáp Huyền Thoại|1|5\n1010301|Giáp Thường|1|1\n1010302|Giáp Tốt|1|2\n1010303|Giáp Hiếm|1|3\n1010304|Giáp Sử Thi|1|4\n1010305|Giáp Huyền Thoại|1|5\n1010401|Giáp Thường|1|1\n1010402|Giáp Tốt|1|2\n1010403|Giáp Hiếm|1|3\n1010404|Giáp Sử Thi|1|4\n1010405|Giáp Huyền Thoại|1|5\n1010406|Giáp Tối Thượng|1|6\n1010407|Giáp Thần Thánh|1|7\n1010501|Giáp Thường|1|1\n1010502|Giáp Tốt|1|2\n1010503|Giáp Hiếm|1|3\n1010504|Giáp Sử Thi|1|4\n1010505|Giáp Huyền Thoại|1|5\n1010506|Giáp Tối Thượng|1|6\n1010507|Giáp Thần Thánh|1|7\n1010601|Giáp Thường|1|1\n1010602|Giáp Tốt|1|2\n1010603|Giáp Hiếm|1|3\n1010604|Giáp Sử Thi|1|4\n1010605|Giáp Huyền Thoại|1|5\n1010606|Giáp Tối Thượng|1|6\n1010607|Giáp Thần Thánh|1|7\n1010701|Giáp Thường|1|1\n1010702|Giáp Tốt|1|2\n1010703|Giáp Hiếm|1|3\n1010704|Giáp Sử Thi|1|4\n1010705|Giáp Huyền Thoại|1|5\n1010706|Giáp Tối Thượng|1|6\n1010707|Giáp Thần Thánh|1|7\n1020101|Mũ Thường|2|1\n1020102|Mũ Tốt|2|2\n1020103|Mũ Hiếm|2|3\n1020104|Mũ Sử Thi|2|4\n1020105|Mũ Huyền Thoại|2|5\n1020201|Mũ Thường|2|1\n1020202|Mũ Tốt|2|2\n1020203|Mũ Hiếm|2|3\n1020204|Mũ Sử Thi|2|4\n1020205|Mũ Huyền Thoại|2|5\n1020301|Mũ Thường"
    "|2|1\n1020302|Mũ Tốt|2|2\n1020303|Mũ Hiếm|2|3\n1020304|Mũ Sử Thi|2|4\n1020305|Mũ Huyền Thoại|2|5\n1020401|Mũ Thường|2|1\n1020402|Mũ Tốt|2|2\n1020403|Mũ Hiếm|2|3\n1020404|Mũ Sử Thi|2|4\n1020405|Mũ Huyền Thoại|2|5\n1020406|Mũ Tối Thượng|2|6\n1020407|Mũ Thần Thánh|2|7\n1020501|Mũ Thường|2|1\n1020502|Mũ Tốt|2|2\n1020503|Mũ Hiếm|2|3\n1020504|Mũ Sử Thi|2|4\n1020505|Mũ Huyền Thoại|2|5\n1020506|Mũ Tối Thượng|2|6\n1020507|Mũ Thần Thánh|2|7\n1020601|Mũ Thường|2|1\n1020602|Mũ Tốt|2|2\n1020603|Mũ Hiếm|2|3\n1020604|Mũ Sử Thi|2|4\n1020605|Mũ Huyền Thoại|2|5\n1020606|Mũ Tối Thượng|2|6\n1020607|Mũ Thần Thánh|2|7\n1020701|Mũ Thường|2|1\n1020702|Mũ Tốt|2|2\n1020703|Mũ Hiếm|2|3\n1020704|Mũ Sử Thi|2|4\n1020705|Mũ Huyền Thoại|2|5\n1020706|Mũ Tối Thượng|2|6\n1020707|Mũ Thần Thánh|2|7\n1030101|Giày Thường|3|1\n1030102|Giày Tốt|3|2\n1030103|Giày Hiếm|3|3\n1030104|Giày Sử Thi|3|4\n1030105|Giày Huyền Thoại|3|5\n1030201|Giày Thường|3|1\n1030202|Giày Tốt|3|2\n1030203|Giày Hiếm|3|3\n1030204|Giày Sử Thi|3|4\n1030205|Giày Huyền Thoại|3|5\n1030301|Giày Thường|3|1\n1030302|Giày Tốt|3|2\n1030303|Giày Hiếm|3|3\n1030304|Giày Sử Thi|3|4\n1030305|Giày Huyền Thoại|3|5\n1030401|Giày Thường|3|1\n1030402|Giày Tốt|3|2\n1030403|Giày Hiếm|3|3\n1030404|Giày Sử Thi|3|4\n1030405|Giày Huyền Thoại|3|5\n1030406|Giày Tối Thượng|3|6\n1030407|Giày Thần Thánh|3|7\n1030501|Giày Thường|3|1\n1030502|Giày Tốt|3|2\n1030503|Giày Hiếm|3|3\n1030504|Giày Sử Thi|3|4\n1030505|Giày Huyền Thoại|3|5\n1030506|Giày Tối Thượng|3|6\n1030507|Giày Thần Thánh|3|7\n1030601|Giày Thường|3|1\n1030602|Giày Tốt|3|2\n1030603|Giày Hiếm|3|3\n1030604|Giày Sử Thi|3|4\n1030605|Giày Huyền Thoại|3|5\n1030606|Giày Tối Thượng|3|6\n1030607|Giày Thần Thánh|3|7\n1030701|Giày Thường|3|1\n1030702|Giày Tốt|3|2\n1030703|Giày Hiếm|3|3\n1030704|Giày Sử Thi|3|4\n1030705"
    "|Giày Huyền Thoại|3|5\n1030706|Giày Tối Thượng|3|6\n1030707|Giày Thần Thánh|3|7\n1040101|Nhẫn Thường|4|1\n1040102|Nhẫn Tốt|4|2\n1040103|Nhẫn Hiếm|4|3\n1040104|Nhẫn Sử Thi|4|4\n1040105|Nhẫn Huyền Thoại|4|5\n1040201|Nhẫn Thường|4|1\n1040202|Nhẫn Tốt|4|2\n1040203|Nhẫn Hiếm|4|3\n1040204|Nhẫn Sử Thi|4|4\n1040205|Nhẫn Huyền Thoại|4|5\n1040301|Nhẫn Thường|4|1\n1040302|Nhẫn Tốt|4|2\n1040303|Nhẫn Hiếm|4|3\n1040304|Nhẫn Sử Thi|4|4\n1040305|Nhẫn Huyền Thoại|4|5\n1040401|Nhẫn Thường|4|1\n1040402|Nhẫn Tốt|4|2\n1040403|Nhẫn Hiếm|4|3\n1040404|Nhẫn Sử Thi|4|4\n1040405|Nhẫn Huyền Thoại|4|5\n1040406|Nhẫn Tối Thượng|4|6\n1040407|Nhẫn Thần Thánh|4|7\n1040501|Nhẫn Thường|4|1\n1040502|Nhẫn Tốt|4|2\n1040503|Nhẫn Hiếm|4|3\n1040504|Nhẫn Sử Thi|4|4\n1040505|Nhẫn Huyền Thoại|4|5\n1040506|Nhẫn Tối Thượng|4|6\n1040507|Nhẫn Thần Thánh|4|7\n1040601|Nhẫn Thường|4|1\n1040602|Nhẫn Tốt|4|2\n1040603|Nhẫn Hiếm|4|3\n1040604|Nhẫn Sử Thi|4|4\n1040605|Nhẫn Huyền Thoại|4|5\n1040606|Nhẫn Tối Thượng|4|6\n1040607|Nhẫn Thần Thánh|4|7\n1040701|Nhẫn Thường|4|1\n1040702|Nhẫn Tốt|4|2\n1040703|Nhẫn Hiếm|4|3\n1040704|Nhẫn Sử Thi|4|4\n1040705|Nhẫn Huyền Thoại|4|5\n1040706|Nhẫn Tối Thượng|4|6\n1040707|Nhẫn Thần Thánh|4|7\n1050101|Ấn Thường|5|1\n1050102|Ấn Tốt|5|2\n1050103|Ấn Hiếm|5|3\n1050104|Ấn Sử Thi|5|4\n1050105|Ấn Huyền Thoại|5|5\n1050201|Ấn Thường|5|1\n1050202|Ấn Tốt|5|2\n1050203|Ấn Hiếm|5|3\n1050204|Ấn Sử Thi|5|4\n1050205|Ấn Huyền Thoại|5|5\n1050301|Ấn Thường|5|1\n1050302|Ấn Tốt|5|2\n1050303|Ấn Hiếm|5|3\n1050304|Ấn Sử Thi|5|4\n1050305|Ấn Huyền Thoại|5|5\n1050401|Ấn Thường|5|1\n1050402|Ấn Tốt|5|2\n1050403|Ấn Hiếm|5|3\n1050404|Ấn Sử Thi|5|4\n1050405|Ấn Huyền Thoại|5|5\n1050406|Ấn Tối Thượng|5|6\n1050407|Ấn Thần Thánh|5|7\n1050501|Ấn Thường|5|1\n1050502|Ấn Tốt|5|2\n1050503|Ấn Hiếm|5|3\n1050504|Ấn Sử Thi|5|4\n1050505|Ấn "
    "Huyền Thoại|5|5\n1050506|Ấn Tối Thượng|5|6\n1050507|Ấn Thần Thánh|5|7\n1050601|Ấn Thường|5|1\n1050602|Ấn Tốt|5|2\n1050603|Ấn Hiếm|5|3\n1050604|Ấn Sử Thi|5|4\n1050605|Ấn Huyền Thoại|5|5\n1050606|Ấn Tối Thượng|5|6\n1050607|Ấn Thần Thánh|5|7\n1050701|Ấn Thường|5|1\n1050702|Ấn Tốt|5|2\n1050703|Ấn Hiếm|5|3\n1050704|Ấn Sử Thi|5|4\n1050705|Ấn Huyền Thoại|5|5\n1050706|Ấn Tối Thượng|5|6\n1050707|Ấn Thần Thánh|5|7\n110001|Linh Vật - Vũ Khí|6|1\n110002|Linh Vật - Vũ Khí|6|2\n110003|Linh Vật - Vũ Khí|6|3\n110004|Linh Vật - Vũ Khí|6|4\n110005|Linh Vật - Vũ Khí|6|5\n110006|Linh Vật - Vũ Khí|6|6\n110007|Linh Vật - Vũ Khí|6|7\n110101|Linh Vật - Giáp|6|1\n110102|Linh Vật - Giáp|6|2\n110103|Linh Vật - Giáp|6|3\n110104|Linh Vật - Giáp|6|4\n110105|Linh Vật - Giáp|6|5\n110106|Linh Vật - Giáp|6|6\n110107|Linh Vật - Giáp|6|7\n110201|Linh Vật - Mũ|6|1\n110202|Linh Vật - Mũ|6|2\n110203|Linh Vật - Mũ|6|3\n110204|Linh Vật - Mũ|6|4\n110205|Linh Vật - Mũ|6|5\n110206|Linh Vật - Mũ|6|6\n110207|Linh Vật - Mũ|6|7\n110301|Linh Vật - Giày|6|1\n110302|Linh Vật - Giày|6|2\n110303|Linh Vật - Giày|6|3\n110304|Linh Vật - Giày|6|4\n110305|Linh Vật - Giày|6|5\n110306|Linh Vật - Giày|6|6\n110307|Linh Vật - Giày|6|7\n110401|Linh Vật - Nhẫn|6|1\n110402|Linh Vật - Nhẫn|6|2\n110403|Linh Vật - Nhẫn|6|3\n110404|Linh Vật - Nhẫn|6|4\n110405|Linh Vật - Nhẫn|6|5\n110406|Linh Vật - Nhẫn|6|6\n110407|Linh Vật - Nhẫn|6|7\n110501|Linh Vật - Dây Chuyền|6|1\n110502|Linh Vật - Dây Chuyền|6|2\n110503|Linh Vật - Dây Chuyền|6|3\n110504|Linh Vật - Dây Chuyền|6|4\n110505|Linh Vật - Dây Chuyền|6|5\n110506|Linh Vật - Dây Chuyền|6|6\n110507|Linh Vật - Dây Chuyền|6|7\n30403|Mảnh Trống Đồng|8|2\n30404|Mảnh Thuận Thiên Kiếm|8|2\n30405|Mảnh Niêu Cơm Thạch Sanh|8|2\n30406|Mảnh Áo Giáp Sắt Thánh Gióng|8|2\n30407|Mảnh Ô Long Đao|8|2\n30408|Mảnh"
    " Cờ Sáu Chữ Vàng|8|2\n30409|Mảnh Binh Thư Yếu Lược|8|2\n30410|Mảnh Chuông Quy Điền|8|2\n30411|Mảnh Sừng Tê Rẽ Nước|8|2\n30412|Mảnh Đàn Thần Thạch Sanh|8|2\n30312|Kim Giáp Hổ Tướng - Mảnh Cường Hóa|7|2";

static const char* kCatalogARTIFACTS =
    "30403|Trống Đồng|4\n30404|Thuận Thiên Kiếm|5\n30405|Niêu Cơm Thạch Sanh|3\n30406|Áo Giáp Sắt Thánh Gióng|3\n30407|Ô Long Đao|5\n30408|Cờ Sáu Chữ Vàng|4\n30409|Binh Thư Yếu Lược|4\n30410|Chuông Quy Điền|5\n30411|Sừng Tê Rẽ Nước|4\n30412|Đàn Thần Thạch Sanh|3";

static const char* kCatalogTITLES =
    "101|Thống Soái Viễn Chinh|5|Attack + 200\n102|Trấn Quốc Tướng Quân|5|Attack + 140\n103|Bình Bắc Tướng Quân|5|Attack + 100\n104|Chinh Phạt Tướng Quân|4|Attack + 60\n111|Trạng Nguyên|5|HPMax + 600\n112|Bảng Nhãn|5|HPMax + 400\n113|Thám Hoa|5|HPMax + 250\n114|Hoàng Giáp|4|HPMax + 150\n123|Duy Ngã Độc Tôn|5|Attack + 150\n121|Thống Soái Tranh Hùng|5|Attack + 100\n122|Thống Soái Mùa|5|";

static const char* kCatalogFRAMES =
    "1|Khung mặc định|1|\n103|Khung Trạng Nguyên|5|HPMax + 600\n104|Khung Bảng Nhãn|5|HPMax + 400\n105|Khung Thám Hoa|5|HPMax + 250\n106|Khung Hoàng Giáp|4|HPMax + 150\n201|Khung Kim Long|5|Attack + 200\n202|Khung Ngân Hổ|5|Attack + 140\n203|Khung Đồng Lân|5|Attack + 100\n204|Khung Thiết Mã|4|Attack + 60\n301|Khung Thống Soái|5|Attack + 100\n302|Khung Duy Ngã Độc Tôn|5|Attack + 150";

static const char* kCatalogAVATARS =
    "1|Avatar 1|1\n2|Avatar 2|2\n3|Avatar 3|3\n4|Avatar 4|2\n5|Avatar 5|3\n6|Avatar 6|3\n7|Avatar 7|2\n9|Avatar 9|2\n10|Avatar 10|3\n11|Avatar 11|2\n9003|Avatar 9003|5\n9004|Avatar 9004|5\n9005|Avatar 9005|5\n9006|Avatar 9006|4\n9101|Kim Giáp Nguyên Soái|5\n9102|Hổ Uy Đại Tướng|5\n9103|Phất Kỳ Tiên Phong|4\n9104|Trường Thương Tráng Sĩ|3\n9105|Avatar 9105|4\n12|Avatar 12|2";

typedef struct { int id; const char* name; unsigned char cat; unsigned char q; } NQSHItemRow;
static NQSHItemRow* gItemRows = NULL;
static int gItemRowCount = 0;
static const char* gItemCatNames[] = {
    "Vũ Khí", "Giáp", "Mũ", "Giày", "Nhẫn", "Ấn", "Linh Vật", "Mảnh Tướng",
    "Mảnh Linh Vật", "Nguyên Liệu", "Bản Vẽ", "Khác"
};
static const char* gQualityNames[] = { "", "Thường", "Tốt", "Hiếm", "Sử Thi", "Huyền Thoại", "Tối Thượng", "Thần Thánh", "Saitama" };

static void load_catalog_blobs(void) {
    if (gItemRowCount) return;
    int cap = 512;
    gItemRows = (NQSHItemRow*)calloc(cap, sizeof(NQSHItemRow));
    const char* p = kCatalogITEMS;
    while (p && *p) {
        const char* nl = strchr(p, '\n');
        size_t len = nl ? (size_t)(nl - p) : strlen(p);
        char buf[256];
        if (len >= sizeof(buf)) len = sizeof(buf) - 1;
        memcpy(buf, p, len); buf[len] = 0;
        char* s1 = strchr(buf, '|'); if (!s1) break;
        *s1 = 0;
        char* s2 = strchr(s1 + 1, '|'); if (!s2) break;
        *s2 = 0;
        char* s3 = strchr(s2 + 1, '|'); if (!s3) break;
        *s3 = 0;
        if (gItemRowCount >= cap) { cap *= 2; gItemRows = (NQSHItemRow*)realloc(gItemRows, cap * sizeof(NQSHItemRow)); }
        NQSHItemRow* r = &gItemRows[gItemRowCount++];
        r->id = atoi(buf);
        r->name = strdup(s1 + 1);
        r->cat = (unsigned char)atoi(s2 + 1);
        r->q = (unsigned char)atoi(s3 + 1);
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

static NSString* runtime_item_name(int id) {
    Il2CppObject* cm = runtime_config_manager();
    if (cm) {
        Il2CppClass* cmk = il2cpp_object_get_class(cm);
        Il2CppField* f = il2cpp_class_get_field_from_name(cmk, "configEquipStat");
        if (f) {
            Il2CppObject* table = il2cpp_field_get_value_object(f, cm);
            if (table) {
                int32_t v = id; void* a[1] = { &v };
                Il2CppClass* tk = il2cpp_object_get_class(table);
                Il2CppObject* rec = call_method(table, tk, "GetConfigByID", 1, a, NULL);
                if (rec) {
                    Il2CppClass* rk = il2cpp_object_get_class(rec);
                    Il2CppField* nf = il2cpp_class_get_field_from_name(rk, "Name");
                    if (nf) {
                        Il2CppObject* ns = il2cpp_field_get_value_object(nf, rec);
                        if (ns) { NSString* s = nsstr((Il2CppString*)ns); if (s && s.length) return s; }
                    }
                }
            }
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
@property (nonatomic, retain) NSArray* titles;      // display title lines
@property (nonatomic, retain) NSArray* subtitles;   // detail line (category/rarity/etc)
@property (nonatomic, retain) NSArray* searchKeys;  // lowercase search blob per row
@property (nonatomic, retain) NSMutableArray* filtered; // indices after search
@property (nonatomic, retain) UISearchBar* search;
@property (nonatomic, assign) BOOL searchable;
@property (nonatomic, copy) void (^onPick)(NSInteger index);
+ (void)showInView:(UIView*)host title:(NSString*)title items:(NSArray*)items subtitles:(NSArray*)subs searchable:(BOOL)searchable onPick:(void (^)(NSInteger index))onPick;
@end

typedef struct { const char* name; const char* getter; int isLong; int kind; } NQSHCurrencyDef;

@interface NQSHMenuController : UIViewController <UITableViewDataSource, UITableViewDelegate, UITextFieldDelegate>
@property (nonatomic, retain) UITableView* table;
@property (nonatomic, retain) UILabel* status;
@property (nonatomic, retain) NSMutableArray* sections;
- (void)buildSections;
- (void)chooseCurrency;
- (void)editCurrencyAtIndex:(NSInteger)idx;
- (void)chooseAllCurrencyInput;
- (void)chooseItem;
- (void)showItemInputSheet:(int)itemId name:(NSString*)name detail:(NSString*)detail;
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
@end

@implementation NQSHChooser
+ (void)showInView:(UIView*)host title:(NSString*)title items:(NSArray*)items subtitles:(NSArray*)subs searchable:(BOOL)searchable onPick:(void (^)(NSInteger))onPick {
    NQSHChooser* c = [[NQSHChooser alloc] init];
    c.titles = items; c.subtitles = subs; c.searchable = searchable; c.onPick = onPick;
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
    CGFloat top = 74;
    UILabel* h = [[UILabel alloc] initWithFrame:CGRectMake(22, top, ov.bounds.size.width - 100, 36)];
    h.text = title; h.textColor = [UIColor colorWithRed:1.0 green:0.85 blue:0.2 alpha:1.0];
    h.font = [UIFont boldSystemFontOfSize:17]; h.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    [ov addSubview:h];
    UIButton* close = [UIButton buttonWithType:UIButtonTypeSystem];
    close.frame = CGRectMake(ov.bounds.size.width - 78, top, 70, 36);
    close.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin;
    [close setTitle:@"Đóng" forState:UIControlStateNormal];
    [close addTarget:c action:@selector(dismiss) forControlEvents:UIControlEventTouchUpInside];
    [ov addSubview:close];

    CGRect tframe = CGRectMake(14, top + 42, ov.bounds.size.width - 28, ov.bounds.size.height - top - 58);
    if (searchable) {
        UISearchBar* sb = [[UISearchBar alloc] initWithFrame:CGRectMake(14, top + 40, ov.bounds.size.width - 28, 44)];
        sb.delegate = c;
        sb.placeholder = @"Tìm theo tên hoặc ID...";
        sb.barStyle = UIBarStyleBlack;
        sb.searchBarStyle = UISearchBarStyleMinimal;
        sb.autoresizingMask = UIViewAutoresizingFlexibleWidth;
        sb.autocapitalizationType = UITextAutocapitalizationTypeNone;
        sb.autocorrectionType = UITextAutocorrectionTypeNo;
        c.search = sb;
        [ov addSubview:sb];
        tframe.origin.y += 46;
        tframe.size.height -= 46;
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
    [c release];
}
- (void)dismiss { [self.overlay removeFromSuperview]; }
- (void)searchBar:(UISearchBar*)sb textDidChange:(NSString*)text {
    [self.filtered removeAllObjects];
    NSString* q = [[text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]] lowercaseString];
    for (NSUInteger i = 0; i < self.titles.count; i++) {
        if (q.length == 0 || [self.searchKeys[i] rangeOfString:q].location != NSNotFound) [self.filtered addObject:@(i)];
    }
    [self.table reloadData];
}
- (void)searchBarSearchButtonClicked:(UISearchBar*)sb { [sb resignFirstResponder]; }
- (NSInteger)tableView:(UITableView*)tv numberOfRowsInSection:(NSInteger)s { return (NSInteger)self.filtered.count; }
- (UITableViewCell*)tableView:(UITableView*)tv cellForRowAtIndexPath:(NSIndexPath*)ip {
    static NSString* cid = @"nqsh_choose_cell";
    UITableViewCell* cell = [tv dequeueReusableCellWithIdentifier:cid];
    if (!cell) {
        cell = [[[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:cid] autorelease];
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
- (void)dealloc {
    [self.overlay release]; [self.table release]; [self.titles release]; [self.subtitles release];
    [self.searchKeys release]; [self.filtered release]; [self.search release]; [self.onPick release];
    [super dealloc];
}
@end

// kind == CK_* uses set_currency_abs; kind >= 100 uses special setters.
enum {
    SK_EXP = 100, SK_LEVEL = 101, SK_REBORN = 102, SK_SCORE = 103,
    SK_CHIPBOX_NORMAL = 104, SK_CHIPBOX_EPIC = 105, SK_PENDING_RANDOM_CHEST = 106
};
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

- (void)dealloc {
    [self.table release]; [self.status release]; [self.sections release];
    [super dealloc];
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
    [rows addObject:[self row:@"item" title:@"Thêm Item / Equip / Linh Vật" detail:@"Tìm kiếm trong 346 mục (tên, ID, rarity)"]];
    [rows addObject:[self row:@"item_id" title:@"Nhập ID thủ công" detail:@"Nhập ID + số lượng"]];
    [self addSection:@"VẬT PHẨM" rows:rows];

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
        cell = [[[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:cid] autorelease];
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
    else if ([kind isEqualToString:@"item"]) [self chooseItem];
    else if ([kind isEqualToString:@"item_id"]) [self promptManualItem];
    else if ([kind isEqualToString:@"grant_title"]) [self chooseTitle];
    else if ([kind isEqualToString:@"grant_frame"]) [self chooseGrantsKind:1];
    else if ([kind isEqualToString:@"grant_avatar"]) [self chooseGrantsKind:2];
    else if ([kind isEqualToString:@"grant_card"]) [self promptCard];
    else if ([kind isEqualToString:@"level"]) [self promptLevel];
    else if ([kind isEqualToString:@"save"]) [self saveAndUpload];
}

#pragma mark - Number input sheet (no sliders)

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
    UILabel* sub = [[UILabel alloc] initWithFrame:CGRectMake(16, 48, box.bounds.size.width - 32, 24)];
    sub.text = subtitle; sub.textColor = [UIColor colorWithWhite:0.7 alpha:1]; sub.font = [UIFont systemFontOfSize:12];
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
    [ch release];
    NQSHBlockHolder* applyH = [[NQSHBlockHolder alloc] init];
    applyH.block = ^{
        if (onApply) onApply(tf.text ?: @"");
        [ov removeFromSuperview];
    };
    objc_setAssociatedObject(apply, "nqsh_block", applyH, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [apply addTarget:self action:@selector(onButtonTap:) forControlEvents:UIControlEventTouchUpInside];
    [applyH release];
    NQSHBlockHolder* closeH = [[NQSHBlockHolder alloc] init];
    closeH.block = ^{ [ov removeFromSuperview]; };
    objc_setAssociatedObject(close, "nqsh_block", closeH, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [close addTarget:self action:@selector(onButtonTap:) forControlEvents:UIControlEventTouchUpInside];
    [closeH release];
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
            void* a[1] = { &t };
            call_method(save, gLocalSaveClass, "SetExp", 1, a, NULL);
            break;
        }
        case SK_LEVEL: {
            int32_t t = (int32_t)target; void* a[1] = { &t };
            call_method(save, gLocalSaveClass, "SetLevel", 1, a, NULL);
            break;
        }
        case SK_REBORN: {
            int32_t t = (int32_t)target; void* a[1] = { &t };
            call_method(save, gLocalSaveClass, "UserInfo_SetRebornCount", 1, a, NULL);
            break;
        }
        case SK_SCORE: {
            int32_t t = (int32_t)target; void* a[1] = { &t };
            call_method(save, gLocalSaveClass, "UserInfo_SetBestScore", 1, a, NULL);
            break;
        }
        case SK_CHIPBOX_NORMAL:
        case SK_CHIPBOX_EPIC: {
            int32_t type = (kind == SK_CHIPBOX_NORMAL) ? 1 : 2;
            int64_t cur = [self readCurrency:def save:save];
            int32_t delta = (int32_t)(target - cur);
            void* a[2] = { &type, &delta };
            call_method(save, gLocalSaveClass, "Modify_KeyChipBoxCount", 2, a, NULL);
            break;
        }
        case SK_PENDING_RANDOM_CHEST: {
            int32_t cur = (int32_t)[self readCurrency:def save:save];
            int32_t delta = (int32_t)(target - cur);
            void* a[1] = { &delta };
            call_method(save, gLocalSaveClass, "Modify_PendingRandomChest", 1, a, NULL);
            break;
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
        int64_t v = [text longLongValue];
        if (v < 0) v = 0;
        ensure_game_classes();
        Il2CppObject* s2 = getsave();
        if (!s2) return;
        [self applyCurrency:def target:v save:s2];
        [self toast:[NSString stringWithFormat:@"Đã set %s = %lld", def.name, v]];
    }];
}

// Multi-row edit for all currencies in one screen.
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
    close.frame = CGRectMake(ov.bounds.size.width - 80, top, 70, 32); [close setTitle:@"Đóng" forState:UIControlStateNormal];
    [ov addSubview:close];
    UIScrollView* scroll = [[UIScrollView alloc] initWithFrame:CGRectMake(0, top + 38, ov.bounds.size.width, ov.bounds.size.height - top - 42)];
    scroll.keyboardDismissMode = UIScrollViewKeyboardDismissModeOnDrag;
    scroll.alwaysBounceVertical = YES;
    [ov addSubview:scroll];
    CGFloat y = 4;
    for (int i = 0; i < kCurrencyCount; i++) {
        NQSHCurrencyDef def = kCurrencies[i];
        UILabel* l = [[UILabel alloc] initWithFrame:CGRectMake(14, y, 190, 34)];
        l.text = [NSString stringWithUTF8String:def.name]; l.textColor = [UIColor whiteColor]; l.font = [UIFont systemFontOfSize:13];
        [scroll addSubview:l];
        UITextField* tf = [[UITextField alloc] initWithFrame:CGRectMake(206, y, ov.bounds.size.width - 220, 34)];
        tf.text = [NSString stringWithFormat:@"%lld", [self readCurrency:def save:save]];
        tf.keyboardType = UIKeyboardTypeNumbersAndPunctuation; tf.autocorrectionType = UITextAutocorrectionTypeNo;
        tf.autocapitalizationType = UITextAutocapitalizationTypeNone;
        tf.backgroundColor = [UIColor colorWithWhite:0.16 alpha:1]; tf.textColor = [UIColor whiteColor];
        tf.font = [UIFont systemFontOfSize:14]; tf.borderStyle = UITextBorderStyleRoundedRect;
        tf.tag = 2000 + i;
        [scroll addSubview:tf];
        y += 40;
    }
    UIButton* apply = [UIButton buttonWithType:UIButtonTypeSystem];
    apply.frame = CGRectMake(14, y + 6, ov.bounds.size.width - 28, 42);
    apply.backgroundColor = [UIColor colorWithRed:0.2 green:0.55 blue:0.95 alpha:1]; apply.layer.cornerRadius = 8;
    [apply setTitle:@"Áp dụng tất cả" forState:UIControlStateNormal]; [apply setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    [scroll addSubview:apply];
    y += 58;
    scroll.contentSize = CGSizeMake(ov.bounds.size.width, y);
    NQSHChooser* ch = [[NQSHChooser alloc] init]; ch.overlay = ov;
    [self.view addSubview:ov];
    objc_setAssociatedObject(self.view, "nqsh_input_ctx", ch, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [ch release];
    NQSHBlockHolder* applyH = [[NQSHBlockHolder alloc] init];
    applyH.block = ^{
        ensure_game_classes();
        Il2CppObject* s2 = getsave(); if (!s2) return;
        for (int i = 0; i < kCurrencyCount; i++) {
            UITextField* tf = (UITextField*)[scroll viewWithTag:2000 + i];
            if (!tf) continue;
            NSString* txt = [tf.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
            if (txt.length == 0) continue; // empty field = skip
            int64_t v = [txt longLongValue]; if (v < 0) v = 0;
            [self applyCurrency:kCurrencies[i] target:v save:s2];
        }
        [self toast:@"Đã áp dụng tất cả tiền tệ"];
    };
    objc_setAssociatedObject(apply, "nqsh_block", applyH, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [apply addTarget:self action:@selector(onButtonTap:) forControlEvents:UIControlEventTouchUpInside];
    [applyH release];
    NQSHBlockHolder* closeH = [[NQSHBlockHolder alloc] init];
    closeH.block = ^{ [ov removeFromSuperview]; };
    objc_setAssociatedObject(close, "nqsh_block", closeH, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [close addTarget:self action:@selector(onButtonTap:) forControlEvents:UIControlEventTouchUpInside];
    [closeH release];
}

#pragma mark - Items

- (void)chooseItem {
    load_catalog_blobs();
    NSMutableArray* titles = [NSMutableArray array];
    NSMutableArray* subs = [NSMutableArray array];
    for (int i = 0; i < gItemRowCount; i++) {
        NQSHItemRow* r = &gItemRows[i];
        [titles addObject:[NSString stringWithFormat:@"%d — %s", r->id, r->name]];
        const char* qa = (r->q && r->q < 9) ? gQualityNames[r->q] : "";
        [subs addObject:[NSString stringWithFormat:@"%s%s%s", gItemCatNames[r->cat], qa[0] ? " • " : "", qa]];
    }
    [NQSHChooser showInView:self.view title:[NSString stringWithFormat:@"CHỌN ITEM (%d)", gItemRowCount] items:titles subtitles:subs searchable:YES onPick:^(NSInteger idx) {
        if (idx < 0 || idx >= gItemRowCount) return;
        NQSHItemRow* r = &gItemRows[idx];
        const char* q = (r->q < 9) ? gQualityNames[r->q] : "";
        NSString* detail = [NSString stringWithFormat:@"%s%s%s", gItemCatNames[r->cat], q[0] ? " • " : "", q];
        [self showItemInputSheet:r->id name:[NSString stringWithUTF8String:r->name] detail:detail];
    }];
}
- (void)showItemInputSheet:(int)itemId name:(NSString*)name detail:(NSString*)detail {
    NSString* title = [NSString stringWithFormat:@"%d — %@", itemId, name];
    [self showNumberSheet:title subtitle:detail initial:@"1" applyTitle:@"Thêm vào kho" onApply:^(NSString* text) {
        int cnt = [text intValue]; if (cnt <= 0) cnt = 1;
        add_item(itemId, cnt);
        [self toast:[NSString stringWithFormat:@"Đã thêm %d x%d (%@)", itemId, cnt, name]];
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
        add_item(iid, cnt);
        NSString* nm = runtime_item_name(iid);
        [self toast:[NSString stringWithFormat:@"Đã thêm %d x%d (%@)", iid, cnt, nm ?: @"?"]];
    }]];
    [self presentViewController:ac animated:YES completion:nil];
}

#pragma mark - Grants (text input, show rarity/detail)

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
