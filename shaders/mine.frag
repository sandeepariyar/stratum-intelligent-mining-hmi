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
        vec2 uv=kind==0?p.xz:vec2(p.x*.716+p.z,p.y+.273*p.z);
        vec3 a=texture(grain,uv*.23).rgb;
        vec3 b=texture(grain,uv*1.234).rgb;
        vec3 c=texture(grain,uv*.611+vec2(.036*a.b,.019*b.b)).rgb;
        if(kind==1)n=normalize(.64*n+.36*normalize(vec3(-.2,.35,sign(n.z))));
        float strata=sin(p.x*.83+p.z*.72+p.y*6.2+4.*a.b);
        n=normalize(n+vec3(a.r-.5,b.r-.5,a.g-.5)*(kind==0?.46:1.04));
        rough=.155+.46*a.b+.44*b.b+.46*c.b+.064*strata;
        albedo*=rough;
        if(kind==0){
            float track=abs(abs(p.z-23.*clamp(round(p.z/23.),0.,1.))-1.15);
            float trackFactor=1.-smoothstep(.19,.42,track+.045*a.r);
            float printPattern=smoothstep(.54,.91,sin(33.*p.x+track*12.+a.b*.78));
            albedo*=.88-.17*trackFactor-.101*trackFactor*printPattern;
            albedo*=mix(vec3(.82,.886,.92),vec3(1.,.924,.81),a.b);
        }
    }
    vec3 toLight=vec3((floor((p.x+3.)/9.)*9.+1.)-p.x,5.25-ht,1.3-3.1*sin(p.z*.522));
    float falloff=1./(1.+.054*dot(toLight,toLight));
    float key=clamp(dot(n,normalize(toLight)),0.,1.);
    float zone=exp(-.009*dot(rel,rel));
    vec3 rgb=vec3(.089,.103,.119)+vec3(.53,.624,.71)*falloff*(.31+1.29*key);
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
    if(kind==0)col+=vec3(.157,.185,.213)*pow(max(0.,dot(normalize(v+normalize(toLight)),n)),22.)*rough;
    if(kind==2&&ht>4.1)col*=.7+.3*abs(sin(p.x*11.));
    if(finish.a>.92)col=albedo*1.4;
    if(surveyMode)col*=.295;
    col=mix(col,vec3(.069,.09,.112),smoothstep(11.,52.,d)*.928);
    FRAGCOLOR=vec4(col,1.);
}
