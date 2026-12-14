VARYING vec3 worldP;
VARYING vec3 worldN;
VARYING vec4 finish;
void MAIN(){
    vec3 p=worldP;
    vec3 n=normalize(worldN);
    vec3 v=CAMERA_POSITION-p;
    float d=length(v);
    v/=max(d,.001);
    float ht=p.y-.021*p.x-.46*sin(.055*p.x);
    vec3 rel=p-machine;
    vec2 local=vec2(dot(rel.xz,heading),dot(rel.xz,vec2(-heading.y,heading.x)));
    if(section && ht>1.3)discard;
    vec2 eye=CAMERA_POSITION.xz-machine.xz;
    float fore=dot(normalize(eye),rel.xz);
    if(kind==1 && length(eye)>5. && fore>2.6 && d<length(eye)+1.7)discard;
    if(kind==2 && !onboard && fore>2.65 && ht<4.645 && (abs(local.y)>3.92||ht>2.) && p.x<67.0)discard;
    if(kind!=0 && (d<1.25 || (ht>4.5 && v.y>.09 && d<15.)))discard;
    if(dot(n,v)<0.)n=-n;
    vec3 albedo=finish.rgb;
    float rough=.0;
    if(kind<2){
        vec2 uv=kind==0?p.xz:vec2(p.x*.798+p.z,p.y+.232*p.z+.075*p.x);
        vec3 a=texture(grain,uv*.23).rgb;
        vec3 b=texture(grain,uv*1.234).rgb;
        vec3 c=texture(grain,uv*.611+vec2(.036*a.b,.019*b.b)).rgb;
        if(kind==1){
            // Cross-project the rock relief on the turnouts and overhead caps.
            vec2 crossUV=vec2(p.x-.734*p.z,p.y+.13*p.x+.087*p.z);
            float blend=.25+.55*abs(dot(n.xz,vec2(.634,.773)));
            vec3 seam=texture(grain,crossUV*.392).rgb;
            a=mix(a,seam,blend);
            b=mix(b,texture(grain,crossUV*1.016).rgb,blend);
            c=mix(c,seam,.57*blend);
        }
        if(kind==1)n=normalize(.78*n+.22*normalize(vec3(-.2,.13,sign(n.z))));
        float strata=sin(p.x*.83+p.z*.72+p.y*6.2+4.*a.b);
        // Use the relief channel at two frequencies to preserve texture in the distance.
        n=normalize(n+vec3(a.r-.5,c.r-.5,a.g-.5)*(kind==0?.42:1.8));
        rough=.035+.603*a.b+.61*b.b+.459*c.b+.055*strata;
        if(kind==1){
            float crack=1.-smoothstep(.17,.398,c.b+.19*(a.b-.5));
            rough*=1.-.49*crack;
            albedo*=mix(vec3(.79,.858,.913),vec3(1.121,1.02,.909),smoothstep(.26,.77,a.b));
            albedo*=.71+.29*smoothstep(.04,1.25,ht);
        }
        albedo*=rough;
        if(kind==0){
            float track=abs(abs(p.z-23.*clamp(round(p.z/23.),0.,1.))-1.15);
            float trackFactor=1.-smoothstep(.19,.42,track+.045*a.r);
            float printPattern=smoothstep(.54,.91,sin(33.*p.x+track*12.+a.b*.78));
            albedo*=.88-.17*trackFactor-.101*trackFactor*printPattern;
            albedo*=mix(vec3(.82,.886,.92),vec3(1.,.924,.81),a.b);
        }
    }
    // Blend adjacent bays. A nearest-lamp switch produces vertical lighting seams.
    float u=fract((p.x-1.)/9.);
    vec3 toLight=vec3(-9.*u,5.25-ht,1.3-3.1*sin(p.z*.522));
    vec3 nextLight=toLight+vec3(9.,0.,0.);
    float falloff=1./(1.+.054*dot(toLight,toLight));
    float other=1./(1.+.054*dot(nextLight,nextLight));
    float key=clamp(dot(n,normalize(toLight)),0.,1.);
    float nextKey=clamp(dot(n,normalize(nextLight)),0.,1.);
    float bay=mix(falloff*(.36+1.23*key),other*(.36+1.23*nextKey),smoothstep(.08,.92,u));
    float zone=exp(-.009*dot(rel,rel));
    vec3 rgb=vec3(.102,.121,.137)+vec3(.63,.724,.803)*bay;
    float beam=exp(-.044*local.y*local.y-.063*(ht-1.42)*(ht-1.42))*smoothstep(2.5,6.1,abs(local.x))*exp(-.004*local.x*local.x);
    rgb+=vec3(.59,.54,.438)*beam+.065*zone;
    float spill=exp(-.142*(local.x+6.03)*(local.x+6.03)-.51*local.y*local.y);
    rgb+=vec3(.132,.044,.023)*spill;
    if(kind==0){
        float oc=exp(-.077*local.x*local.x-.52*local.y*local.y);
        float contact=exp(-2.51*pow(abs(abs(local.x)-1.95),2.)-5.*pow(abs(abs(local.y)-1.15),2.));
        rgb*=max(.08,1.-.94*oc-.6*contact);
    }
    vec3 col=albedo*rgb;
    if(kind==0){
        float s0=pow(max(0.,dot(normalize(v+normalize(toLight)),n)),25.);
        float s1=pow(max(0.,dot(normalize(v+normalize(nextLight)),n)),25.);
        col+=vec3(.176,.206,.229)*mix(s0,s1,smoothstep(.0,1.,u))*rough;
    }
    if(kind==2&&ht>4.1)col*=.7+.3*abs(sin(p.x*11.));
    if(finish.a>.92)col=albedo*1.4;
    if(surveyMode)col*=.295;
    col=mix(col,vec3(.069,.09,.112),smoothstep(11.,52.,d)*.928);
    FRAGCOLOR=vec4(col,1.);
}
