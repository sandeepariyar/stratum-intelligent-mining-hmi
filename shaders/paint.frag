VARYING vec3 worldP;
VARYING vec3 worldN;
VARYING vec4 finish;
VARYING vec3 obj;
void MAIN(){
    vec3 n=normalize(worldN);
    vec3 v=normalize(CAMERA_POSITION-worldP);
    if(dot(n,v)<0.)n=-n;
    float metal=step(.16,finish.a)*(1.-step(.4,finish.a));
    float rubber=step(.4,finish.a)*(1.-step(.6,finish.a));
    vec3 base=finish.rgb;
    // Lock variation to the part, including tyres and telescoping assemblies.
    vec2 uv=vec2(obj.x+.77*obj.z,obj.y+.414*obj.z);
    vec3 grit=texture(scuff,uv*.58).rgb;
    vec3 grain=texture(scuff,uv*vec2(2.1,3.8)).rgb;
    float patchiness=grit.b-.51;
    float h=worldP.y-deck;
    float soil=studio ? .0 : 1.-smoothstep(-.13,2.52,h+.55*patchiness);
    if(!clay){
        n=normalize(n+vec3(grit.r-.5,grain.r-.5,grit.g-.5)*(.022+.06*soil+.076*rubber));
    }
    vec3 r=reflect(-v,n);
    float edge=pow(1.-clamp(dot(n,v),0.,1.),3.);
    vec3 light=normalize(vec3(.48,.91,.35));
    vec3 fill=normalize(vec3(-.72,.46,-.81));
    float l=max(dot(n,light),0.);
    float k=max(dot(n,fill),0.);
    float ao=.62+.38*smoothstep(-.12,1.12,h);
    if(clay)base=vec3(.69,.7,.705)*(.78+.36*length(base));
    float key=studio?1.:.88+.12*cos((worldP.x-1.)*.69813);
    vec3 col=base*(vec3(.47,.515,.577)+vec3(.64,.62,.571)*l*key+.295*k+max(n.y,0.)*.132);
    float spec=pow(max(0.,dot(r,light)),35.)+.62*pow(max(0.,dot(r,fill)),22.);
    // The broad ceiling bounce and two horizontal strips also define the glass.
    float sky=smoothstep(-.12,.5,r.y);
    float strip=smoothstep(.854,.985,abs(dot(r,vec3(.0,.39,.921))));
    float reflectionBand=exp(-abs(r.y-.15)*36.)+.47*exp(-abs(r.y-.244)*50.);
    float specMask=(1.-rubber*.76)*(1.-soil*.22);
    col+=(spec*(.223+metal*.22)+(.161+.185*metal)*edge)*vec3(.85,.926,1.)*specMask;
    col+=vec3(.79,.894,1.)*specMask*(.11+.178*metal)*(.44*sky+.59*strip+.36*reflectionBand);
    if(!clay&&finish.a>.63&&finish.a<.84){
        float band=smoothstep(-.33,.59,r.y);
        float win=exp(-abs(r.y-.097)*23.)+.54*exp(-abs(r.y-.27)*34.);
        float roof=smoothstep(.815,.853,abs(r.z))*(1.-smoothstep(.88,.943,abs(r.z)));
        col=vec3(.065,.124,.152)+vec3(.134,.217,.271)*band+.17*edge;
        col+=vec3(.59,.72,.79)*(.18*win+.09*roof+.15*strip+.34*spec);
        col+=vec3(.115,.161,.173)*smoothstep(.0,.11,r.y+.247+.108*r.x);
        col*=.80+.20*smoothstep(2.21,2.92,obj.y);
        col+=vec3(.04,.04,.034)*patchiness;
    }else if(!clay&&finish.a>.92){
        col=base*1.25;
    }else if(!clay){
        vec3 scratches=texture(scuff,uv*vec2(.34,12.)).rgb;
        float fine=smoothstep(.68,.87,scratches.b+.16*patchiness);
        float chipped=smoothstep(.74,.897,grit.b+.46*(grain.b-.5));
        float finishWear=studio?.25:1.;
        col*=1.+(.16+.48*soil+.20*metal)*patchiness+.31*finishWear*(grain.b-.53);
        col=mix(col,vec3(.29,.284,.26),chipped*(.22+.44*soil)*finishWear);
        col+=fine*(.049+.11*metal)*finishWear;
        if(!studio){
            col*=vec3(.865,.906,.942)+.12*key;
            float dust=soil*clamp(.17+.37*patchiness+.27*(grain.b-.46),.015,.47);
            col=mix(col,vec3(.415,.346,.248),dust);
            col+=vec3(.054,.048,.036)*max(n.y,0.)*(.44+grit.b);
        }
    }
    col=mix(col,vec3(.11,.88,.86),accent*.55);
    FRAGCOLOR=vec4(col*ao*fade,transparency);
}
