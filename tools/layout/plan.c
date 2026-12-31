// Offline GPT planner. Reads snapshots only. Has no block-device access path.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef unsigned char byte;
enum { SECTOR = 512, SNAP = (8 + 33) * SECTOR, BACK = SNAP - SECTOR };
typedef struct { byte raw[SNAP]; } Image;
static const char *names[] = {
    "NVC","RMB","EBT","RBL","DFI","EKS","MSC","BKA","USP","MDM","MLO","MRO",
    "BKB","MDA","LOG","MRW","BKC","BKD","LNX","LN1","SOS","BKE","PST",
    "APP","AP1","CAC","UDA","STO"
};
static const uint32_t starts[] = {
    4096,8192,12288,28672,45056,53248,57344,65536,86016,131072,139264,147456,
    155648,229376,245760,262144,270336,327680,393216,425984,458752,491520,
    499712,524288,8912896,8929280,9715712
};
static const byte basic[] = {
    0xa2,0xa0,0xd0,0xeb,0xe5,0xb9,0x33,0x44,0x87,0xc0,0x68,0xb6,0xb7,0x26,0x99,0xc7
};
static const byte zero[128];
static uint32_t sectors;

static void require(int pass, const char *why) {
    if (!pass) { fprintf(stderr, "%s\n", why); exit(1); }
}
static uint32_t u32(const byte *p) {
    uint32_t n;
    memcpy(&n, p, sizeof(n));
    return n;
}
static uint32_t lba(const byte *p) {
    require(!u32(p+4), "Unsupported 64-bit sector address");
    return u32(p);
}
static void put(byte *p, uint32_t n) { memcpy(p, &n, sizeof(n)); }
static uint32_t crc(const byte *p, size_t len) {
    uint32_t c = ~0U;
    while (len--) {
        c ^= *p++;
        for (int i=0; i<8; i++) c = (c>>1) ^ ((c&1) ? 0xedb88320U : 0);
    }
    return ~c;
}
static byte *part(Image *img, unsigned n) { return img->raw+512+128*(n-1); }
static byte *backup_table(Image *img) {
    uint32_t at = lba(img->raw+BACK+72);
    require(at >= sectors-33 && at <= sectors-8, "Unexpected secondary GPT offset");
    return img->raw+SNAP-(sectors-at)*512;
}
static void seal(byte *h, uint32_t entries_crc) {
    put(h+88, entries_crc);
    put(h+16, 0);
    put(h+16, crc(h,92));
}
static void load(Image *img, const char *name) {
    FILE *f = fopen(name,"rb");
    require(f && fread(img,1,SNAP,f)==SNAP && fgetc(f)==EOF && !ferror(f), "Missing or incomplete snapshot");
    fclose(f);
}
static void save(const void *buf, size_t bytes, const char *name) {
    FILE *f = fopen(name,"wb");
    require(f && fwrite(buf,1,bytes,f)==bytes && !fclose(f), "Cannot save plan");
}
// Accept only contiguous, identified pisces partitions. Use the handset's own
// last usable LBA and secondary table position, including on larger eMMCs.
static const char *validate(Image *img) {
    byte *p=img->raw, *b=p+BACK, *entries=part(img,1);
    uint32_t count=u32(p+80), end=lba(p+48);
    require((count==27 || count==28) && u32(p+84)==128, "Unsupported GPT shape");
    require(lba(p+40)==4096 && end>=9715712+2097152 && end<sectors-33 &&
            (end+1)%2048==0, "Unexpected usable range");
    require(!memcmp(entries,backup_table(img),3584), "Primary/secondary entries differ");
    require(memcmp(p+56,zero,16) && !memcmp(p+56,b+56,16), "Disk GUID mismatch");
    uint32_t crc_entries=crc(entries,count*128);
    for (int k=0; k<2; k++) {
        byte *h=k ? b : p, temp[92];
        memcpy(temp,h,92);
        seal(temp,crc_entries);
        require(!memcmp(h,"EFI PART",8) && u32(h+8)==65536 && u32(h+12)==92 &&
                !u32(h+20) && !memcmp(temp,h,92), "Invalid header or CRC");
        require(lba(h+24)==(k ? sectors-1 : 1) && lba(h+32)==(k ? 1 : sectors-1) &&
                lba(h+40)==4096 && lba(h+48)==end && u32(h+80)==count &&
                u32(h+84)==128 && (k || lba(h+72)==2), "Unexpected GPT geometry");
    }
    int sto=memcmp(part(img,28),zero,128)!=0;
    require(!sto || count==28, "Unexpected data in GPT padding");
    uint32_t next=4096;
    int target=!sto;
    for (int n=1; n<=27+sto; n++) {
        byte *e=part(img,n), name[72]={0};
        for (size_t j=0; names[n-1][j]; j++) name[2*j]=names[n-1][j];
        require(!memcmp(e,basic,16) && memcmp(e+16,zero,16) && !memcmp(e+48,zero,8) &&
                !memcmp(e+56,name,72), "Unexpected partition type, name, GUID or flags");
        for (int j=1; j<n; j++)
            require(memcmp(e+16,part(img,j)+16,16), "Duplicate partition GUID");
        uint32_t start=lba(e+32), last=lba(e+40);
        require(start==next && last>=start && last<=end && start%2048==0, "Gap, overlap or alignment error");
        if (n<=24) require(start==starts[n-1], "Protected boundary changed");
        if (n<=27 && start!=starts[n-1]) target=0;
        next=last+1;
    }
    require(next==end+1, "Unexpected tail space");
    uint32_t app=lba(part(img,24)+40)+1-524288;
    if (target) return "READY";
    if (app>=8388608) return "OTHER_LARGE";
    require(app>=1310720 && lba(part(img,26)+40)+1-lba(part(img,26)+32)==786432,
            "Unsupported APP or cache size");
    if (sto) {
        require(app==1310720 && lba(part(img,26)+32)==3145728 &&
                lba(part(img,28)+32)==11272192, "Unknown split storage layout");
        return "SPLIT";
    }
    return app==1310720 && lba(part(img,26)+32)==3145728 ? "MERGED" : "LEGACY";
}
static void finish(Image *img) {
    byte *p=img->raw;
    memcpy(backup_table(img),part(img,1),3584);
    uint32_t hash=crc(part(img,1),u32(p+80)*128);
    seal(p,hash);
    seal(p+BACK,hash);
}
static void expand(Image *img) {
    byte *p=img->raw;
    for (int n=24; n<=27; n++) {
        put(part(img,n)+32,starts[n-1]);
        put(part(img,n)+40,n==27 ? lba(p+48) : starts[n]-1);
    }
    memset(part(img,28),0,128);
    finish(img);
}
// Original split layout. Keep the old end-of-usable-space and all live GUIDs.
// A merged disk has no STO GUID to reuse, so give that new partition a UUID.
static void restore_stock(Image *img) {
    static const uint32_t first[]={524288,1835008,3145728,3932160,11272192};
    byte *p=img->raw, *sto=part(img,28);
    put(p+80,28);
    put(p+BACK+80,28);
    memset(sto,0,128);
    memcpy(sto,basic,16);
    FILE *rng=fopen("/dev/urandom","rb");
    require(rng && fread(sto+16,1,16,rng)==16 && !fclose(rng),"Cannot create STO identifier");
    sto[23]=(sto[23]&15)|64;
    sto[24]=(sto[24]&63)|128;
    memcpy(sto+56,"S\0T\0O",6);
    for (int n=24; n<=28; n++) {
        put(part(img,n)+32,first[n-24]);
        put(part(img,n)+40,n==28 ? lba(p+48) : first[n-23]-1);
    }
    finish(img);
}
static void describe(Image *img, const char *name) {
    FILE *f=fopen(name,"w");
    require(f!=NULL,"Cannot save partition list");
    for (int n=1; n<=28; n++) {
        byte *e=part(img,n);
        if (!memcmp(e,zero,128)) continue;
        uint32_t start=lba(e+32);
        fprintf(f,"%d %u %u %s\n",n,start,lba(e+40)-start+1,names[n-1]);
    }
    require(!ferror(f) && !fclose(f),"Cannot write partition list");
}
int main(int argc, char **argv) {
    static Image src,dst;
    require(argc==3,"Usage: plan check|expand|restore sectors");
    char *end;
    unsigned long size=strtoul(argv[2],&end,10);
    require(!*end && size>=24000000 && size<=134217728, "Unsupported eMMC capacity");
    sectors=(uint32_t)size;
    load(&src,"current");
    const char *state=validate(&src);
    describe(&src,"before.parts");
    dst=src;
    if (!strcmp(argv[1],"expand")) {
        require(strcmp(state,"OTHER_LARGE"),"Nonstandard large APP: stop for manual review");
        if (strcmp(state,"READY")) expand(&dst);
        require(!strcmp(validate(&dst),"READY"),"Invalid target layout");
    } else if (!strcmp(argv[1],"restore")) {
        require(strcmp(state,"OTHER_LARGE"),"Nonstandard large APP: stop for manual review");
        if (strcmp(state,"SPLIT")) restore_stock(&dst);
        require(!strcmp(validate(&dst),"SPLIT"),"Invalid factory layout");
    } else require(!strcmp(argv[1],"check"),"Unknown action");
    require(!memcmp(part(&src,1),part(&dst,1),23*128),"Protected entries changed");
    describe(&dst,"after.parts");
    save(dst.raw,4096,"newh");
    save(backup_table(&dst),3584,"newt");
    save(dst.raw+BACK,512,"newb");
    save(&dst,SNAP,"expected");
    printf("%s %u %u %s\n",state,lba(src.raw+BACK+72),
           (lba(part(&src,24)+40)+1-524288)/2048,memcmp(&src,&dst,SNAP) ? "CHANGE":"SAME");
    return 0;
}
